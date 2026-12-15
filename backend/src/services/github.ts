import { env } from "../config.js";
import { log } from "../util/logger.js";

const API_BASE = "https://api.github.com";

export class GitHubError extends Error {
  constructor(
    message: string,
    readonly status: number,
  ) {
    super(message);
    this.name = "GitHubError";
  }
}

export interface RepoInfo {
  full_name: string;
  html_url: string;
  description: string | null;
  stargazers_count: number;
  owner: { login: string };
  default_branch: string;
}

export interface ReleaseAsset {
  name: string;
  browser_download_url: string;
  size: number;
  content_type: string;
}

export interface Release {
  tag_name: string;
  name: string | null;
  published_at: string;
  html_url: string;
  assets: ReleaseAsset[];
}

interface CacheEntry {
  value: unknown;
  expiresAt: number;
}

/** Short-lived in-memory cache to keep the GitHub rate limit far away. */
const memoryCache = new Map<string, CacheEntry>();

function cacheGet<T>(key: string): T | undefined {
  const hit = memoryCache.get(key);
  if (!hit) return undefined;
  if (hit.expiresAt < Date.now()) {
    memoryCache.delete(key);
    return undefined;
  }
  return hit.value as T;
}

function cacheSet(key: string, value: unknown, ttlMs: number): void {
  memoryCache.set(key, { value, expiresAt: Date.now() + ttlMs });
}

async function apiFetch<T>(path: string, accept?: string): Promise<T> {
  const headers: Record<string, string> = {
    Accept: accept ?? "application/vnd.github+json",
    "X-GitHub-Api-Version": "2022-11-28",
    "User-Agent": "openstore-backend",
  };
  if (env.GITHUB_TOKEN) headers.Authorization = `Bearer ${env.GITHUB_TOKEN}`;

  const res = await fetch(`${API_BASE}${path}`, { headers });

  if (res.status === 403 || res.status === 429) {
    const remaining = res.headers.get("x-ratelimit-remaining");
    log.warn("GitHub rate limit hit", { path, status: res.status, remaining });
    throw new GitHubError("GitHub API rate limit exceeded", res.status);
  }
  if (res.status === 404) throw new GitHubError("Not found on GitHub", 404);
  if (!res.ok) {
    throw new GitHubError(`GitHub API error ${res.status} for ${path}`, res.status);
  }
  return (await res.json()) as T;
}

/** Repository metadata (stars, description, owner). TTL 10 min. */
export async function getRepo(owner: string, repo: string): Promise<RepoInfo> {
  const key = `repo:${owner}/${repo}`;
  const cached = cacheGet<RepoInfo>(key);
  if (cached) return cached;
  const info = await apiFetch<RepoInfo>(`/repos/${owner}/${repo}`);
  cacheSet(key, info, 10 * 60_000);
  return info;
}

/** Latest release (or null when the repo has none). TTL 10 min. */
export async function getLatestRelease(owner: string, repo: string): Promise<Release | null> {
  const key = `release:${owner}/${repo}`;
  const cached = cacheGet<Release | null>(key);
  if (cached !== undefined) return cached;
  try {
    const release = await apiFetch<Release>(`/repos/${owner}/${repo}/releases/latest`);
    cacheSet(key, release, 10 * 60_000);
    return release;
  } catch (err) {
    if (err instanceof GitHubError && err.status === 404) {
      cacheSet(key, null, 10 * 60_000); // remember "no releases" too
      return null;
    }
    throw err;
  }
}

/**
 * README as raw markdown (GitHub renders it for us client-side).
 * Uses the raw media type so we get text, not JSON.
 */export async function getReadme(owner: string, repo: string): Promise<string | null> {
  const key = `readme:${owner}/${repo}`;
  const cached = cacheGet<string>(key);
  if (cached !== undefined) return cached;

  const headers: Record<string, string> = {
    Accept: "application/vnd.github.raw+json",
    "X-GitHub-Api-Version": "2022-11-28",
    "User-Agent": "openstore-backend",
  };
  if (env.GITHUB_TOKEN) headers.Authorization = `Bearer ${env.GITHUB_TOKEN}`;

  const res = await fetch(`${API_BASE}/repos/${owner}/${repo}/readme`, { headers });
  if (res.status === 404) {
    cacheSet(key, null, 30 * 60_000);
    return null;
  }
  if (!res.ok) throw new GitHubError(`Failed to fetch README (${res.status})`, res.status);

  const text = await res.text();
  cacheSet(key, text, 30 * 60_000);
  return text;
}

export interface LatestCommit {
  sha: string;
  shortSha: string;
  committedAt: string;
}

interface CommitPayload {
  sha: string;
  commit: {
    committer: { date: string } | null;
    author: { date: string } | null;
  };
}

/**
 * Latest commit on the default branch — version source for update files with
 * `type: new-commit` (projects that don't publish GitHub Releases).
 * Returns the short SHA (7 chars) + commit date. TTL 10 min.
 */
export async function getLatestCommit(owner: string, repo: string): Promise<LatestCommit> {
  const key = `commit:${owner}/${repo}`;
  const cached = cacheGet<LatestCommit>(key);
  if (cached) return cached;

  const commits = await apiFetch<CommitPayload[]>(`/repos/${owner}/${repo}/commits`);
  const head = commits[0];
  if (!head) throw new GitHubError("Repository has no commits", 409);
  const date = head.commit.committer?.date ?? head.commit.author?.date;
  if (!date) throw new GitHubError("Latest commit has no timestamp", 502);

  const result: LatestCommit = {
    sha: head.sha,
    shortSha: head.sha.slice(0, 7),
    committedAt: date,
  };
  cacheSet(key, result, 10 * 60_000);
  return result;
}

/** Test helper: wipe the in-memory cache. */
export function clearGitHubCache(): void {
  memoryCache.clear();
}