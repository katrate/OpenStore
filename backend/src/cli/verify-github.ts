/**
 * Verifies the GitHub integration end-to-end without needing the database:
 *   npm run verify:github [owner/repo]
 * Checks: API reachability, rate limit, repo metadata, latest release, README.
 */
import { getLatestRelease, getReadme, getRepo, GitHubError } from "../services/github.js";

const target = process.argv[2] ?? "junegunn/fzf";

function parseTarget(arg: string): [string, string] {
  const [owner, repo] = arg.split("/");
  if (!owner || !repo) {
    console.error("Usage: npm run verify:github [owner/repo]");
    process.exit(1);
  }
  return [owner, repo];
}

interface RateLimit {
  limit: string | null;
  remaining: string | null;
  reset: string | null;
}

async function showRateLimit(): Promise<void> {
  const res = await fetch("https://api.github.com/rate_limit", {
    headers: {
      Accept: "application/vnd.github+json",
      "User-Agent": "openstore-backend",
      ...(process.env.GITHUB_TOKEN
        ? { Authorization: `Bearer ${process.env.GITHUB_TOKEN}` }
        : {}),
    },
  });
  const body = (await res.json()) as {
    resources: { core: RateLimit; search: RateLimit };
  };
  const core = body.resources.core;
  const reset = core.reset ? new Date(Number(core.reset) * 1000).toLocaleTimeString() : "?";
  console.log(
    `  rate limit : ${core.remaining}/${core.limit} left (resets ${reset})` +
      (process.env.GITHUB_TOKEN ? "  [authenticated]" : "  [unauthenticated]"),
  );
}

async function main(): Promise<void> {
  const [owner, repo] = parseTarget(target);
  console.log(`OpenStore GitHub integration check → github.com/${owner}/${repo}\n`);

  console.log("1. API reachability");
  await showRateLimit();

  console.log("2. Repo metadata");
  const info = await getRepo(owner, repo);
  console.log(`  ok: "${info.full_name}" ★ ${info.stargazers_count}`);
  console.log(`      description: ${info.description?.slice(0, 80) ?? "(none)"}`);

  console.log("3. Latest release");
  const release = await getLatestRelease(owner, repo);
  if (release) {
    console.log(`  ok: ${release.tag_name} published ${release.published_at}`);
    console.log(`      ${release.assets.length} asset(s):`);
    for (const asset of release.assets.slice(0, 5)) {
      console.log(`        - ${asset.name} (${Math.round(asset.size / 1024)} KB)`);
    }
  } else {
    console.log("  (no releases in this repo - store will show no install button)");
  }

  console.log("4. README");
  const readme = await getReadme(owner, repo);
  console.log(readme ? `  ok: ${readme.length} chars of markdown` : "  (no README)");

  console.log("\nAll GitHub integrations working.");
}

main().catch((err) => {
  console.error(`\nFAILED: ${err instanceof Error ? err.message : String(err)}`);
  if (err instanceof GitHubError) console.error(`  (GitHub status ${err.status})`);
  process.exit(1);
});
