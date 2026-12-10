import { Router } from "express";
import { query } from "../db/pool.js";
import { toListing } from "../domain/mapper.js";
import type { ItemRow, ListingItem } from "../domain/types.js";
import { sendErr, sendOk } from "../util/http.js";

/** Full listing, refreshed at most once per 5 minutes (DB is the source after a scan). */
let cached: { data: ListingItem[]; expiresAt: number } | null = null;
const CACHE_MS = 5 * 60_000;

export function invalidateIndexCache(): void {
  cached = null;
}

export const indexRouter = Router();

indexRouter.get("/", async (_req, res) => {
  try {
    if (cached && cached.expiresAt > Date.now()) {
      return sendOk(res, cached.data);
    }
    const rows = await query<ItemRow>(
      `SELECT * FROM items WHERE active ORDER BY name ASC`,
    );
    const data = rows.map(toListing);
    cached = { data, expiresAt: Date.now() + CACHE_MS };
    return sendOk(res, data);
  } catch (err) {
    return sendErr(res, err instanceof Error ? err.message : "Failed to load index");
  }
});
