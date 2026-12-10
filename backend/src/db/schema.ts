/**
 * Database schema - single source of truth (idempotent DDL).
 * Kept as a TS string so `tsc` builds need no asset-copy step.
 */
export const SCHEMA_SQL = `
CREATE TABLE IF NOT EXISTS items (
  id                TEXT PRIMARY KEY,
  name              TEXT NOT NULL,
  github_url        TEXT NOT NULL,
  github_owner      TEXT NOT NULL,
  github_repo       TEXT NOT NULL,
  category          TEXT NOT NULL,
  logo              TEXT,
  screenshots       JSONB NOT NULL DEFAULT '[]',
  description       TEXT,
  readme            TEXT,
  readme_source     TEXT NOT NULL DEFAULT 'repo',
  tags              JSONB NOT NULL DEFAULT '[]',
  author            TEXT,
  release_flags     JSONB NOT NULL DEFAULT '{}',
  stars             INTEGER NOT NULL DEFAULT 0,
  latest_version    TEXT,
  latest_release_at TIMESTAMPTZ,
  download_count    INTEGER NOT NULL DEFAULT 0,
  first_seen_at     TIMESTAMPTZ NOT NULL DEFAULT now(),
  last_synced_at    TIMESTAMPTZ NOT NULL DEFAULT now(),
  manifest          JSONB NOT NULL DEFAULT '{}',
  body              TEXT NOT NULL DEFAULT '',
  active            BOOLEAN NOT NULL DEFAULT true
);

CREATE INDEX IF NOT EXISTS idx_items_active ON items (active);
CREATE INDEX IF NOT EXISTS idx_items_category ON items (category);
CREATE INDEX IF NOT EXISTS idx_items_stars ON items (stars DESC);
CREATE INDEX IF NOT EXISTS idx_items_downloads ON items (download_count DESC);
CREATE INDEX IF NOT EXISTS idx_items_release_at ON items (latest_release_at DESC NULLS LAST);
CREATE INDEX IF NOT EXISTS idx_items_first_seen ON items (first_seen_at DESC);

CREATE TABLE IF NOT EXISTS download_daily (
  item_id   TEXT NOT NULL REFERENCES items (id) ON DELETE CASCADE,
  platform  TEXT NOT NULL,
  day       DATE NOT NULL DEFAULT (now() AT TIME ZONE 'utc')::date,
  count     INTEGER NOT NULL DEFAULT 0,
  PRIMARY KEY (item_id, platform, day)
);

CREATE INDEX IF NOT EXISTS idx_download_daily_day ON download_daily (day DESC);
`;

/** Migrate: run idempotent DDL on boot. */
export async function migrate(queryFn: (sql: string) => Promise<unknown>): Promise<void> {
  await queryFn(SCHEMA_SQL);
}
