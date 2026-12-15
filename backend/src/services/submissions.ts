import { readdir, readFile } from "node:fs/promises";
import path from "node:path";
import { env } from "../config.js";
import { log } from "../util/logger.js";
import { parseSubmissions, isStoreFile } from "../domain/manifest.js";
import { parseUpdateFile, isUpdateFile, type UpdateFile } from "../domain/update_file.js";
import type { Submission } from "../domain/types.js";

interface RemoteFile {
  name: string;
  type: string;
  download_url: string | null;
}

type FilePredicate = (filename: string) => boolean;

/** List + read matching files from the local submissions dir (development mode). */
async function listLocal(isTarget: FilePredicate): Promise<Array<{ filename: string; content: string }>> {
  const dir = path.resolve(env.SUBMISSIONS_DIR!);
  const entries = await readdir(dir, { withFileTypes: true });
  const files = entries.filter((e) => e.isFile() && isTarget(e.name));
  return Promise.all(
    files.map(async (e) => ({
      filename: e.name,
      content: await readFile(path.join(dir, e.name), "utf8"),
    })),
  );
}

/**
 * List + download matching files from the submissions repo on GitHub.
 * Listing uses the contents API (1 request); file bodies come from
 * raw.githubusercontent.com which is NOT rate-limited like the API.
 */
async function listRemote(isTarget: FilePredicate): Promise<Array<{ filename: string; content: string }>> {
  if (!env.STORE_REPO) {
    throw new Error(
      "STORE_REPO is not set - remote submissions listing needs the owner/repo that holds submissions/ (or set SUBMISSIONS_DIR for local mode)",
    );
  }
  const headers: Record<string, string> = {
    Accept: "application/vnd.github+json",
    "X-GitHub-Api-Version": "2022-11-28",
    "User-Agent": "openstore-backend",
  };
  if (env.GITHUB_TOKEN) headers.Authorization = `Bearer ${env.GITHUB_TOKEN}`;

  const url = `https://api.github.com/repos/${env.STORE_REPO}/contents/submissions?ref=${encodeURIComponent(env.STORE_BRANCH)}`;
  const res = await fetch(url, { headers });
  if (!res.ok) {
    throw new Error(`Failed to list submissions/ in ${env.STORE_REPO} (HTTP ${res.status})`);
  }
  const entries = (await res.json()) as RemoteFile[];
  const targets = entries.filter((e) => e.type === "file" && isTarget(e.name));

  return Promise.all(
    targets.map(async (e) => {
      if (!e.download_url) throw new Error(`No download URL for ${e.name}`);
      const body = await fetch(e.download_url);
      if (!body.ok) throw new Error(`Failed to download ${e.name} (HTTP ${body.status})`);
      return { filename: e.name, content: await body.text() };
    }),
  );
}

async function listFiles(isTarget: FilePredicate): Promise<Array<{ filename: string; content: string }>> {
  return env.SUBMISSIONS_DIR ? listLocal(isTarget) : listRemote(isTarget);
}

export interface LoadResult {
  submissions: Submission[];
  errors: Array<{ filename: string; error: string }>;
}

/** Load and parse every submission (local dir in dev, GitHub in production). */
export async function loadSubmissions(): Promise<LoadResult> {
  const useLocal = Boolean(env.SUBMISSIONS_DIR);
  const files = await listFiles(isStoreFile);
  log.info("Loaded submission files", { mode: useLocal ? "local" : "github", count: files.length });
  const result = parseSubmissions(files);
  if (result.errors.length > 0) {
    log.warn("Some submissions failed to parse", {
      errors: result.errors.map((e) => `${e.filename}: ${e.error}`),
    });
  }
  return result;
}

export interface LoadUpdatesResult {
  /** slug → parsed update file (later files win on duplicate slugs). */
  updates: Map<string, UpdateFile>;
  errors: Array<{ filename: string; error: string }>;
}

/** Load and parse every `<slug>.update.yaml` trigger file. */
export async function loadUpdates(): Promise<LoadUpdatesResult> {
  const updates = new Map<string, UpdateFile>();
  const errors: Array<{ filename: string; error: string }> = [];

  let files: Array<{ filename: string; content: string }>;
  try {
    files = await listFiles(isUpdateFile);
  } catch (err) {
    // A listings failure already surfaces via loadSubmissions; don't double-fail.
    log.warn("Could not list update files", {
      error: err instanceof Error ? err.message : String(err),
    });
    return { updates, errors };
  }

  for (const file of files) {
    try {
      const parsed = parseUpdateFile(file.filename, file.content);
      updates.set(parsed.slug, parsed);
    } catch (err) {
      errors.push({
        filename: file.filename,
        error: err instanceof Error ? err.message : String(err),
      });
    }
  }
  if (errors.length > 0) {
    log.warn("Some update files failed to parse", {
      errors: errors.map((e) => `${e.filename}: ${e.error}`),
    });
  }
  return { updates, errors };
}

const ID_RE = /^[a-z0-9]+(?:-[a-z0-9]+)*$/;

/** Raw body of one submissions file, or null when it doesn't exist. */
async function readOne(filename: string): Promise<string | null> {
  if (env.SUBMISSIONS_DIR) {
    try {
      return await readFile(path.resolve(env.SUBMISSIONS_DIR, filename), "utf8");
    } catch (err) {
      if ((err as NodeJS.ErrnoException).code === "ENOENT") return null;
      throw err;
    }
  }
  if (!env.STORE_REPO) {
    throw new Error("STORE_REPO is not set - cannot fetch submissions from GitHub");
  }
  const branch = encodeURIComponent(env.STORE_BRANCH);
  const url = `https://raw.githubusercontent.com/${env.STORE_REPO}/${branch}/submissions/${encodeURIComponent(filename)}`;
  const res = await fetch(url);
  if (res.status === 404) return null;
  if (!res.ok) throw new Error(`Failed to download ${filename} (HTTP ${res.status})`);
  return res.text();
}

/**
 * Read exactly one `<slug>.store.md` (used by the instant-refresh path so a
 * single-item update costs 1 raw fetch instead of a full directory listing).
 * Returns null when the listing doesn't exist. Throws on I/O failures.
 */
export async function readStoreFile(slug: string): Promise<string | null> {
  if (!ID_RE.test(slug)) throw new Error(`invalid slug '${slug}'`);
  return readOne(`${slug}.store.md`);
}

/** Read exactly one `<slug>.update.yaml`, or null when absent. */
export async function readUpdateFile(slug: string): Promise<string | null> {
  if (!ID_RE.test(slug)) throw new Error(`invalid slug '${slug}'`);
  return readOne(`${slug}.update.yaml`);
}
