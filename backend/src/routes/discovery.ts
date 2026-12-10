import { Router } from "express";
import type { Response } from "express";
import { query } from "../db/pool.js";
import { toListing } from "../domain/mapper.js";
import type { ItemRow, ListingItem } from "../domain/types.js";
import { sendErr, sendOk } from "../util/http.js";

export const discoveryRouter = Router();

async function run(
  res: Response,
  sql: string,
  params: unknown[] = [],
): Promise<void> {
  try {
    const rows = await query<ItemRow>(sql, params);
    const data: ListingItem[] = rows.map(toListing);
    sendOk(res, data);
  } catch (err) {
    sendErr(res, err instanceof Error ? err.message : "Query failed");
  }
}

/** Highest GitHub stars (the store's "Top" section). */
discoveryRouter.get("/trending", (_req, res) =>
  run(res, `SELECT * FROM items WHERE active ORDER BY stars DESC LIMIT 50`),
);

/** Most downloads from this store (last 30 days, then lifetime). */
discoveryRouter.get("/top-downloads", (_req, res) =>
  run(
    res,
    `SELECT i.* FROM items i
     WHERE i.active
     ORDER BY (
       SELECT COALESCE(SUM(d.count), 0) FROM download_daily d
       WHERE d.item_id = i.id AND d.day > (now() AT TIME ZONE 'utc')::date - 30
     ) DESC, i.download_count DESC
     LIMIT 50`,
  ),
);

/** Recently added to the store. */
discoveryRouter.get("/new", (_req, res) =>
  run(res, `SELECT * FROM items WHERE active ORDER BY first_seen_at DESC LIMIT 50`),
);

/** One category, stars first. */
discoveryRouter.get("/category/:category", (req, res) =>
  run(
    res,
    `SELECT * FROM items WHERE active AND category = $1 ORDER BY stars DESC LIMIT 100`,
    [req.params.category],
  ),
);
