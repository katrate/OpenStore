import { Router } from "express";
import { query } from "../db/pool.js";
import { toDetail } from "../domain/mapper.js";
import type { ItemRow } from "../domain/types.js";
import { sendErr, sendOk } from "../util/http.js";

export const itemsRouter = Router();

itemsRouter.get("/:id", async (req, res) => {
  try {
    const rows = await query<ItemRow>(
      `SELECT * FROM items WHERE id = $1 AND active`,
      [req.params.id],
    );
    const row = rows[0];
    if (!row) return sendErr(res, `Item '${req.params.id}' not found`, 404);
    return sendOk(res, toDetail(row));
  } catch (err) {
    return sendErr(res, err instanceof Error ? err.message : "Failed to load item");
  }
});

/**
 * Source-code ZIP for items without a runnable release on this platform.
 * Redirects to GitHub's archive of the default branch (HEAD.zip), which is
 * what "clone this repo" gives you. No GitHub API call involved.
 */
itemsRouter.get("/:id/source.zip", async (req, res) => {
  try {
    const rows = await query<{ github_owner: string; github_repo: string }>(
      `SELECT github_owner, github_repo FROM items WHERE id = $1 AND active`,
      [req.params.id],
    );
    const row = rows[0];
    if (!row) return sendErr(res, `Item '${req.params.id}' not found`, 404);
    return res.redirect(302, `https://github.com/${row.github_owner}/${row.github_repo}/archive/HEAD.zip`);
  } catch (err) {
    return sendErr(res, err instanceof Error ? err.message : "Failed to resolve source archive");
  }
});
