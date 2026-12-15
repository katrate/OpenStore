import { timingSafeEqual } from "node:crypto";
import { Router } from "express";
import { refreshItem, runScan, ItemNotFoundError } from "../services/scanner.js";
import { env } from "../config.js";
import { log } from "../util/logger.js";
import { sendErr, sendOk } from "../util/http.js";

export const adminRouter = Router();

/** Constant-time token comparison so the secret can't be guessed byte-by-byte. */
function tokenMatches(provided: string, expected: string): boolean {
  const a = Buffer.from(provided);
  const b = Buffer.from(expected);
  if (a.length !== b.length) return false;
  return timingSafeEqual(a, b);
}

const SLUG_RE = /^[a-z0-9]+(?:-[a-z0-9]+)*$/;

/**
 * On-demand scan / refresh trigger.
 *
 * - `POST {}` → full scan (hourly loop equivalent, on demand)
 * - `POST {"id":"<slug>"}` → instant refresh of ONE listing — used by the
 *   auto-merge-update GitHub Action right after a `<slug>.update.yaml` PR
 *   merges, so the new version appears in the store within seconds instead
 *   of waiting for the hourly scan.
 *
 * Protected by the ADMIN_TOKEN secret; disabled entirely when unset.
 */
adminRouter.post("/scan", (req, res) => {
  const token = env.ADMIN_TOKEN;
  if (!token) {
    sendErr(res, "Admin endpoints disabled (set ADMIN_TOKEN)", 404);
    return;
  }

  const header = req.headers.authorization ?? "";
  const provided = header.startsWith("Bearer ") ? header.slice(7) : "";
  if (!tokenMatches(provided, token)) {
    sendErr(res, "Unauthorized", 401);
    return;
  }

  const body = (req.body ?? {}) as { id?: unknown };
  const id = body.id;
  if (id !== undefined && (typeof id !== "string" || !SLUG_RE.test(id))) {
    sendErr(res, "id must be a slug like 'my-app' (lowercase letters, digits, single hyphens)", 400);
    return;
  }

  void (async () => {
    try {
      const summary = id === undefined ? await runScan() : await refreshItem(id);
      log.info(id === undefined ? "On-demand scan triggered" : "On-demand item refresh triggered", {
        id: typeof id === "string" ? id : "(all)",
        scanned: summary.scanned,
        updated: summary.updated,
        failed: summary.failed,
      });
      sendOk(res, summary);
    } catch (err) {
      if (err instanceof ItemNotFoundError) {
        sendErr(res, err.message, 404);
        return;
      }
      log.error("On-demand scan failed", {
        error: err instanceof Error ? err.message : String(err),
      });
      sendErr(res, "Scan failed", 500);
    }
  })();
});
