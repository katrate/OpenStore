import { Router } from "express";
import { query } from "../db/pool.js";
import { sendErr, sendOk } from "../util/http.js";
import { log } from "../util/logger.js";

export const downloadRouter = Router();

const PLATFORMS = new Set(["android", "windows", "macos", "linux", "ios"]);

interface DownloadBody {
  itemId?: unknown;
  platform?: unknown;
  version?: unknown;
}

/** Record a download so the store can build Top/trending sections. */
downloadRouter.post("/", async (req, res) => {
  const body = (req.body ?? {}) as DownloadBody;
  const { itemId, platform, version } = body;

  if (typeof itemId !== "string" || itemId.trim() === "") {
    return sendErr(res, "itemId is required", 400);
  }
  if (typeof platform !== "string" || !PLATFORMS.has(platform)) {
    return sendErr(res, `platform must be one of: ${[...PLATFORMS].join(", ")}`, 400);
  }

  try {
    const updated = await query<{ id: string }>(
      `UPDATE items SET download_count = download_count + 1
       WHERE id = $1 AND active
       RETURNING id`,
      [itemId],
    );
    if (updated.length === 0) return sendErr(res, `Item '${itemId}' not found`, 404);

    await query(
      `INSERT INTO download_daily (item_id, platform, count) VALUES ($1, $2, 1)
       ON CONFLICT (item_id, platform, day) DO UPDATE SET count = download_daily.count + 1`,
      [itemId, platform],
    );

    log.info("Download recorded", {
      itemId,
      platform,
      version: typeof version === "string" ? version : undefined,
    });
    return sendOk(res, { recorded: true });
  } catch (err) {
    return sendErr(res, err instanceof Error ? err.message : "Failed to record download");
  }
});

/** Per-item download counts (for the detail screen + update badges). */
downloadRouter.get("/:itemId", async (req, res) => {
  try {
    const rows = await query<{ total: number }>(
      `SELECT COALESCE(SUM(count), 0)::int AS total
       FROM download_daily WHERE item_id = $1`,
      [req.params.itemId],
    );
    return sendOk(res, { total: rows[0]?.total ?? 0 });
  } catch (err) {
    return sendErr(res, err instanceof Error ? err.message : "Failed to load counts");
  }
});
