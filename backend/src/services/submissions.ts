import { readdir, readFile } from "node:fs/promises";
import path from "node:path";
import { env } from "../config.js";
import { log } from "../util/logger.js";
import { parseSubmissions, isStoreFile } from "../domain/manifest.js";
import type { Submission } from "../domain/types.js";

interface RemoteFile {
  name: string;
  type: string;
  download_url: string | null;
}

/** List *.store.md files from the local submissions dir (development mode). */
async function listLocal(): Promise<Array<{ filename: string; content: string }>> {
  const dir = path.resolve(env.SUBMISSIONS_DIR!);
  const entries = await readdir(dir, { withFileTypes: true });
  const files = entries.filter((e) => e.isFile() && isStoreFile(e.name));
  return Promise.all(
    files.map(async (e) => ({
      filename: e.name,
      content: await readFile(path.join(dir, e.name), "utf8"),
    })),
  );
}

/**
 * List + download *.store.md from the submissions repo on GitHub.
 * Listing uses the contents API (1 request); file bodies come from
 * raw.githubusercontent.com which is NOT rate-limited like the API.
 */
async function listRemote(): Promise<Array<{ filename: string; content: string }>> {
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
  const manifests = entries.filter((e) => e.type === "file" && isStoreFile(e.name));

  return Promise.all(
    manifests.map(async (e) => {
      if (!e.download_url) throw new Error(`No download URL for ${e.name}`);
      const body = await fetch(e.download_url);
      if (!body.ok) throw new Error(`Failed to download ${e.name} (HTTP ${body.status})`);
      return { filename: e.name, content: await body.text() };
    }),
  );
}

export interface LoadResult {
  submissions: Submission[];
  errors: Array<{ filename: string; error: string }>;
}

/** Load and parse every submission (local dir in dev, GitHub in production). */
export async function loadSubmissions(): Promise<LoadResult> {
  const useLocal = Boolean(env.SUBMISSIONS_DIR);
  const files = useLocal ? await listLocal() : await listRemote();
  log.info("Loaded submission files", { mode: useLocal ? "local" : "github", count: files.length });
  const result = parseSubmissions(files);
  if (result.errors.length > 0) {
    log.warn("Some submissions failed to parse", {
      errors: result.errors.map((e) => `${e.filename}: ${e.error}`),
    });
  }
  return result;
}
