import pg from "pg";
import { env } from "../config.js";

const { Pool } = pg;

function createPool(): pg.Pool {
  if (!env.DATABASE_URL) {
    throw new Error(
      "DATABASE_URL is not set - copy .env.example to .env and add your Neon connection string",
    );
  }
  const url = new URL(env.DATABASE_URL);
  const isNeon = url.hostname.endsWith("neon.tech");
  const wantsSsl = url.searchParams.get("sslmode") === "require" || isNeon;

  return new Pool({
    connectionString: env.DATABASE_URL,
    max: 5, // free-tier friendly: Neon limits concurrent connections
    idleTimeoutMillis: 30_000,
    connectionTimeoutMillis: 10_000,
    ...(wantsSsl ? { ssl: { rejectUnauthorized: false } } : {}),
  });
}

// Lazy: created on first query so DB-free tools (`scan -- --dry`,
// `verify:github`) can import this module without a DATABASE_URL.
let instance: pg.Pool | null = null;

export function getPool(): pg.Pool {
  if (!instance) instance = createPool();
  return instance;
}

export async function query<T extends pg.QueryResultRow>(
  text: string,
  params: unknown[] = [],
): Promise<T[]> {
  const result = await getPool().query<T>(text, params as never[]);
  return result.rows;
}

export async function closePool(): Promise<void> {
  if (instance) {
    await instance.end();
    instance = null;
  }
}
