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
