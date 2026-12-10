import { Router } from "express";
import { query } from "../db/pool.js";
import { sendOk } from "../util/http.js";

export const healthRouter = Router();

/**
 * Health endpoint - also the UptimeRobot keep-alive target (ping every 5 min
 * so Render's free tier never sleeps the service).
 */
healthRouter.get("/", async (_req, res) => {
  let db: "up" | "down" = "down";
  try {
    await query("SELECT 1");
    db = "up";
  } catch {
    db = "down";
  }
  sendOk(
    res,
    {
      status: db === "up" ? "ok" : "degraded",
      db,
      uptimeSec: Math.round(process.uptime()),
      time: new Date().toISOString(),
    },
    db === "up" ? 200 : 503,
  );
});
