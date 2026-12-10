import { createApp } from "./app.js";
import { assertServerEnv, env } from "./config.js";
import { closePool, query } from "./db/pool.js";
import { migrate } from "./db/schema.js";
import { startScanner } from "./services/scanner.js";
import { log } from "./util/logger.js";

async function bootstrap(): Promise<void> {
  assertServerEnv();

  // 1. Idempotent schema migration
  await migrate((sql) => query(sql));
  log.info("Database schema ready");

  // 2. Hourly GitHub scan (first run shortly after boot)
  startScanner();

  // 3. HTTP API
  const app = createApp();
  const server = app.listen(env.PORT, () => {
    log.info("OpenStore API listening", {
      port: env.PORT,
      mode: env.SUBMISSIONS_DIR ? "local-submissions" : "github-submissions",
      storeRepo: env.STORE_REPO,
    });
  });

  const shutdown = async (signal: string): Promise<void> => {
    log.info(`Received ${signal}, shutting down`);
    server.close(() => {
      void closePool().finally(() => process.exit(0));
    });
    // Force-exit if something hangs (Render free tier restarts anyway)
    setTimeout(() => process.exit(1), 10_000).unref();
  };
  process.on("SIGINT", () => void shutdown("SIGINT"));
  process.on("SIGTERM", () => void shutdown("SIGTERM"));
}

bootstrap().catch((err) => {
  log.error("Failed to start server", {
    error: err instanceof Error ? err.message : String(err),
  });
  process.exit(1);
});
