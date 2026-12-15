import { query } from "../db/pool.js";
import { loadSubmissions, loadUpdates, readStoreFile, readUpdateFile } from "./submissions.js";
import { getLatestRelease, getLatestCommit, getReadme, getRepo, GitHubError } from "./github.js";
import { parseSubmission } from "../domain/manifest.js";
import { parseUpdateFile, type UpdateFile } from "../domain/update_file.js";
import { log } from "../util/logger.js";
import { env } from "../config.js";
import type { Submission } from "../domain/types.js";

export interface ScanSummary {
  scanned: number;
  updated: number;
  failed: number;
  deactivated: number;
  errors: Array<{ id: string; error: string }>;
}

/** Thrown by refreshItem when submissions/<slug>.store.md does not exist. */
export class ItemNotFoundError extends Error {
  constructor(id: string) {
    super(`Item '${id}' not found in submissions/`);
    this.name = "ItemNotFoundError";
  }
}

interface RepoFacts {
  stars: number;
  description: string | null;
  author: string;
}

/**
 * Fetch everything GitHub knows about one submission. Never throws for expected gaps.
 *
 * Version source: `update?.type === 'new-commit'` → latest commit (short SHA),
 * otherwise (or no update file) → latest GitHub Release tag.
 */
export async function gatherFacts(sub: Submission, update?: UpdateFile): Promise<{
  facts: RepoFacts;
  readme: string | null;
  readmeSource: "manifest" | "repo";
  latestVersion: string | null;
  latestReleaseAt: string | null;
}> {
  const repo = await getRepo(sub.githubOwner, sub.githubRepo);

  let latestVersion: string | null = null;
  let latestReleaseAt: string | null = null;

  if (update?.type === "new-commit") {
    try {
      const head = await getLatestCommit(sub.githubOwner, sub.githubRepo);
      latestVersion = head.shortSha;
      latestReleaseAt = head.committedAt;
    } catch (err) {
      if (!(err instanceof GitHubError)) throw err;
      log.warn("Commit fetch failed, continuing", { repo: repo.full_name, error: err.message });
    }
  } else {
    let release: Awaited<ReturnType<typeof getLatestRelease>> = null;
    try {
      release = await getLatestRelease(sub.githubOwner, sub.githubRepo);
    } catch (err) {
      if (!(err instanceof GitHubError)) throw err;
      log.warn("Release fetch failed, continuing", { repo: repo.full_name, error: err.message });
    }
    latestVersion = release?.tag_name ?? null;
    latestReleaseAt = release?.published_at ?? null;
  }

  let readme: string | null = null;
  let readmeSource: "manifest" | "repo" = "repo";
  if (sub.readme !== undefined) {
    readme = sub.readme;
    readmeSource = "manifest";
  } else {
    try {
      readme = await getReadme(sub.githubOwner, sub.githubRepo);
    } catch (err) {
      if (!(err instanceof GitHubError)) throw err;
      log.warn("README fetch failed, continuing", { repo: repo.full_name, error: err.message });
    }
  }

  return {
    facts: {
      stars: repo.stargazers_count,
      description: sub.description ?? repo.description,
      author: sub.author ?? repo.owner.login,
    },
    readme,
    readmeSource,
    latestVersion,
    latestReleaseAt,
  };
}

const UPSERT_SQL = `
INSERT INTO items (
  id, name, github_url, github_owner, github_repo, category, logo, screenshots,
  description, readme, readme_source, tags, author, release_flags, stars,
  latest_version, latest_release_at, manifest, body, active, last_synced_at
) VALUES (
  $1, $2, $3, $4, $5, $6, $7, $8,
  $9, $10, $11, $12, $13, $14, $15,
  $16, $17, $18, $19, true, now()
)
ON CONFLICT (id) DO UPDATE SET
  name              = EXCLUDED.name,
  github_url        = EXCLUDED.github_url,
  github_owner      = EXCLUDED.github_owner,
  github_repo       = EXCLUDED.github_repo,
  category          = EXCLUDED.category,
  logo              = EXCLUDED.logo,
  screenshots       = EXCLUDED.screenshots,
  description       = COALESCE(EXCLUDED.description, items.description),
  readme            = COALESCE(EXCLUDED.readme, items.readme),
  readme_source     = EXCLUDED.readme_source,
  tags              = EXCLUDED.tags,
  author            = EXCLUDED.author,
  release_flags     = EXCLUDED.release_flags,
  stars             = EXCLUDED.stars,
  latest_version    = EXCLUDED.latest_version,
  latest_release_at = EXCLUDED.latest_release_at,
  manifest          = EXCLUDED.manifest,
  body              = EXCLUDED.body,
  active            = true,
  last_synced_at    = now()`;

async function upsertItem(sub: Submission, update?: UpdateFile): Promise<void> {
  const { facts, readme, readmeSource, latestVersion, latestReleaseAt } = await gatherFacts(sub, update);

  const { id, name, github, githubOwner, githubRepo, category, release } = sub;
  const { stars, description, author } = facts;

  await query(UPSERT_SQL, [
    id,
    name,
    github,
    githubOwner,
    githubRepo,
    category,
    sub.logoUrl ?? null,
    JSON.stringify(sub.screenshotUrls),
    description,
    readme,
    readmeSource,
    JSON.stringify(sub.tags ?? []),
    author,
    JSON.stringify(release),
    stars,
    latestVersion,
    latestReleaseAt,
    JSON.stringify(stripOversized(sub)),
    sub.body,
  ]);
}

/** Keep the stored manifest lean: drop bulky override text already stored in columns. */
function stripOversized(sub: Submission): Record<string, unknown> {
  const { readme: _readme, body: _body, ...rest } = sub as Submission & Record<string, unknown>;
  return rest;
}

/**
 * Apply an update file to a submission, ignoring it when the declared
 * githubURL doesn't match the manifest (a manifest change must go through a
 * reviewed PR, never an update file).
 */
function reconcileUpdate(sub: Submission, update: UpdateFile | undefined): UpdateFile | undefined {
  if (!update) return undefined;
  if (update.githubURL !== sub.github) {
    log.warn("Update file githubURL does not match the manifest - ignored", {
      id: sub.id,
      updateFile: update.githubURL,
      manifest: sub.github,
    });
    return undefined;
  }
  return update;
}

let running = false;

/** Full scan: parse all submissions, sync GitHub facts, deactivate removed ones. */
export async function runScan(): Promise<ScanSummary> {
  if (running) {
    log.info("Scan already running - skipped");
    return { scanned: 0, updated: 0, failed: 0, deactivated: 0, errors: [] };
  }
  running = true;
  const startedAt = Date.now();
  const summary: ScanSummary = { scanned: 0, updated: 0, failed: 0, deactivated: 0, errors: [] };

  try {
    const { submissions, errors } = await loadSubmissions();
    summary.errors.push(...errors.map((e) => ({ id: e.filename, error: e.error })));
    summary.failed += errors.length;

    const { updates, errors: updateErrors } = await loadUpdates();
    summary.errors.push(...updateErrors.map((e) => ({ id: e.filename, error: e.error })));

    for (const sub of submissions) {
      summary.scanned += 1;
      try {
        const update = reconcileUpdate(sub, updates.get(sub.id));
        await upsertItem(sub, update);
        summary.updated += 1;
      } catch (err) {
        summary.failed += 1;
        const message = err instanceof Error ? err.message : String(err);
        summary.errors.push({ id: sub.id, error: message });
        log.error("Failed to sync item", { id: sub.id, error: message });
      }
    }

    // Listings removed from submissions/ go dark but keep their download history.
    const ids = submissions.map((s) => s.id);
    if (ids.length > 0) {
      const rows = await query<{ id: string }>(
        `UPDATE items SET active = false
         WHERE active AND NOT (id = ANY($1::text[]))
         RETURNING id`,
        [ids],
      );
      summary.deactivated = rows.length;
    } else {
      await query(`UPDATE items SET active = false WHERE active`);
    }

    log.info("Scan complete", {
      ms: Date.now() - startedAt,
      ...summary,
      errors: summary.errors.length,
    });
    return summary;
  } finally {
    running = false;
  }
}

/**
 * Instant refresh of ONE listing: reads just `<slug>.store.md` and its
 * optional `<slug>.update.yaml` (1-2 raw fetches, no directory listing),
 * then upserts. Used by POST /api/v1/admin/scan {id} when a `.update.yaml`
 * PR merges. Throws ItemNotFoundError when the listing doesn't exist.
 */
export async function refreshItem(id: string): Promise<ScanSummary> {
  const summary: ScanSummary = { scanned: 0, updated: 0, failed: 0, deactivated: 0, errors: [] };
  const startedAt = Date.now();

  const storeText = await readStoreFile(id);
  if (storeText === null) throw new ItemNotFoundError(id);
  summary.scanned = 1;

  let sub: Submission;
  try {
    sub = parseSubmission(`${id}.store.md`, storeText);
  } catch (err) {
    summary.failed = 1;
    summary.errors.push({ id, error: err instanceof Error ? err.message : String(err) });
    log.error("Refresh failed: manifest invalid", { id, error: summary.errors[0]?.error });
    return summary;
  }

  let update: UpdateFile | undefined;
  const updateText = await readUpdateFile(id);
  if (updateText !== null) {
    try {
      update = reconcileUpdate(sub, parseUpdateFile(`${id}.update.yaml`, updateText));
    } catch (err) {
      // A broken update file must not block the refresh — fall back to the
      // default version source (GitHub Release).
      log.warn("Update file invalid - refreshing with default version source", {
        id,
        error: err instanceof Error ? err.message : String(err),
      });
    }
  }

  try {
    await upsertItem(sub, update);
    summary.updated = 1;
  } catch (err) {
    summary.failed = 1;
    const message = err instanceof Error ? err.message : String(err);
    summary.errors.push({ id, error: message });
    log.error("Refresh failed", { id, error: message });
  }

  log.info("Item refresh complete", { ms: Date.now() - startedAt, id, ...summary });
  return summary;
}

/** Kick off the hourly loop (immediate first run, then every SCAN_INTERVAL_MS). */
export function startScanner(): void {
  const interval = env.SCAN_INTERVAL_MS;
  const tick = async () => {
    try {
      await runScan();
    } catch (err) {
      log.error("Scan failed", { error: err instanceof Error ? err.message : String(err) });
    }
  };

  // First run shortly after boot so the API has data without waiting an hour.
  setTimeout(tick, 3_000);
  const timer = setInterval(tick, interval);
  timer.unref?.();
  log.info("Scanner started", { intervalMs: interval });
}
