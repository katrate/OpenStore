/**
 * Manual scan: `npm run scan` — writes to the database.
 * Dry run (no DB needed): `npm run scan -- --dry` — parses every submission,
 * fetches GitHub facts and prints what WOULD be stored.
 */
import { closePool, query } from "../db/pool.js";
import { migrate } from "../db/schema.js";
import { gatherFacts, runScan } from "../services/scanner.js";
import { loadSubmissions } from "../services/submissions.js";

async function dryRun(): Promise<void> {
  const { submissions, errors } = await loadSubmissions();

  console.log(`\nDRY RUN - ${submissions.length} submission(s), ${errors.length} error(s)\n`);
  for (const err of errors) {
    console.log(`  PARSE FAIL ${err.filename}: ${err.error}`);
  }

  let ok = 0;
  for (const sub of submissions) {
    try {
      const facts = await gatherFacts(sub);
      ok += 1;
      console.log(`  OK   ${sub.id}`);
      console.log(`       name     : ${sub.name}  [${sub.category}]`);
      console.log(`       repo     : ${sub.github}  ★ ${facts.facts.stars}`);
      console.log(`       author   : ${facts.facts.author}`);
      console.log(`       release  : ${facts.latestVersion ?? "(none)"}`);
      console.log(
        `       platforms: ${Object.entries(sub.release)
          .filter(([k, v]) => k !== "linux_formats" && v === "y")
          .map(([k]) => k)
          .join(", ") || "(none)"}`,
      );
      console.log(
        `       readme   : ${facts.readme === null ? "(missing)" : `${facts.readme.length} chars (${facts.readmeSource})`}`,
      );
      console.log(`       assets   : ${sub.logoUrl ? "logo" : "no logo"}, ${sub.screenshotUrls.length} screenshot(s)`);
      console.log("");
    } catch (err) {
      console.log(`  FAIL ${sub.id}: ${err instanceof Error ? err.message : String(err)}`);
    }
  }

  console.log(`Dry run complete: ${ok}/${submissions.length} items ready for the store.`);
  process.exit(ok === submissions.length && errors.length === 0 ? 0 : 1);
}

async function main(): Promise<void> {
  if (process.argv.includes("--dry")) {
    await dryRun();
    return;
  }
  await migrate((sql) => query(sql));
  const summary = await runScan();
  console.log(JSON.stringify(summary, null, 2));
  await closePool();
  process.exit(summary.failed > 0 ? 1 : 0);
}

main().catch((err) => {
  console.error(err);
  process.exit(1);
});
