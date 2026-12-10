import { query } from "../db/pool.js";
import { loadSubmissions } from "./submissions.js";
import { getLatestRelease, getReadme, getRepo, GitHubError } from "./github.js";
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

interface RepoFacts {
  stars: number;
  description: string | null;
  author: string;
}

/** Fetch everything GitHub knows about one submission. Never throws for expected gaps. */
export async function gatherFacts(sub: Submission): Promise<{
  facts: RepoFacts;
  readme: string | null;
  readmeSource: "manifest" | "repo";
  latestVersion: string | null;
  latestReleaseAt: string | null;
}> {
  const repo = await getRepo(sub.githubOwner, sub.githubRepo);

  let release: Awaited<ReturnType<typeof getLatestRelease>> = null;
  try {
    release = await getLatestRelease(sub.githubOwner, sub.githubRepo);
  } catch (err) {
    if (!(err instanceof GitHubError)) throw err;
    log.warn("Release fetch failed, continuing", { repo: repo.full_name, error: err.message });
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
    latestVersion: release?.tag_name ?? null,
    latestReleaseAt: release?.published_at ?? null,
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

async function upsertItem(sub: Submission): Promise<void> {
  const { facts, readme, readmeSource, latestVersion, latestReleaseAt } = await gatherFacts(sub);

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

    for (const sub of submissions) {
      summary.scanned += 1;
      try {
        await upsertItem(sub);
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
