import "dotenv/config";
import { z } from "zod";

const envSchema = z.object({
  // Optional at import time so tools like `verify:github` run without a DB.
  // The server enforces presence via assertServerEnv() before boot.
  DATABASE_URL: z.string().default(""),
  STORE_REPO: z.string().default(""),
  STORE_BRANCH: z.string().default("main"),
  GITHUB_TOKEN: z.string().optional(),
  /** Shared secret for POST /api/v1/admin/scan; empty string disables the route. */
  ADMIN_TOKEN: z.string().default(""),
  SUBMISSIONS_DIR: z.string().optional(),
  PORT: z.coerce.number().int().positive().default(8080),
  SCAN_INTERVAL_MS: z.coerce.number().int().positive().default(3_600_000),
  NODE_ENV: z.enum(["development", "test", "production"]).default("development"),
});

export type Env = z.infer<typeof envSchema>;

function loadEnv(): Env {
  const parsed = envSchema.safeParse(process.env);
  if (!parsed.success) {
    const issues = parsed.error.issues
      .map((i) => `  - ${i.path.join(".")}: ${i.message}`)
      .join("\n");
    throw new Error(`Invalid environment configuration:\n${issues}`);
  }
  return parsed.data;
}

export const env: Env = loadEnv();

export const isProd = env.NODE_ENV === "production";

const OWNER_REPO_RE = /^[A-Za-z0-9_.-]+\/[A-Za-z0-9_.-]+$/;

/**
 * Strict validation for the HTTP server / scanner boot path.
 * Diagnostic CLIs (verify:github) intentionally skip this.
 */
export function assertServerEnv(): void {
  const problems: string[] = [];
  if (!env.DATABASE_URL) {
    problems.push("DATABASE_URL is required (Neon connection string - see .env.example)");
  }
  if (!OWNER_REPO_RE.test(env.STORE_REPO)) {
    problems.push("STORE_REPO must be set to owner/repo (the repo holding submissions/)");
  }
  if (problems.length > 0) {
    throw new Error(`Invalid environment configuration:\n  - ${problems.join("\n  - ")}`);
  }
}
