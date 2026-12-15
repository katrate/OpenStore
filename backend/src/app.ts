import cors from "cors";
import express, { type Express, type NextFunction, type Request, type Response } from "express";
import { sendErr } from "./util/http.js";
import { downloadRouter } from "./routes/download.js";
import { healthRouter } from "./routes/health.js";
import { indexRouter } from "./routes/index.js";
import { itemsRouter } from "./routes/items.js";
import { discoveryRouter } from "./routes/discovery.js";
import { adminRouter } from "./routes/admin.js";
import { log } from "./util/logger.js";

/** Build the Express app (exported separately from bootstrap for testing). */
export function createApp(): Express {
  const app = express();

  app.disable("x-powered-by");
  app.use(cors());
  app.use(express.json({ limit: "64kb" }));

  // Access log (skip health pings to keep UptimeRobot noise out of the logs)
  app.use((req, _res, next) => {
    if (!req.path.endsWith("/health")) {
      log.debug("request", { method: req.method, path: req.path });
    }
    next();
  });

  const api = express.Router();
  api.use("/health", healthRouter);
  api.use("/index", indexRouter);
  api.use("/items", itemsRouter);
  api.use("/download", downloadRouter);
  api.use("/admin", adminRouter);
  // discoveryRouter declares its own /trending, /top-downloads, /new, /category paths
  api.use(discoveryRouter);

  app.use("/api/v1", api);

  app.get("/", (_req, res) => {
    res.json({
      success: true,
      data: { name: "OpenStore API", docs: "/api/v1/health" },
    });
  });

  app.use("/api", (_req, res) => sendErr(res, "Not found", 404));

  app.use((err: unknown, _req: Request, res: Response, _next: NextFunction) => {
    log.error("Unhandled error", { error: err instanceof Error ? err.message : String(err) });
    sendErr(res, "Internal server error", 500);
  });

  return app;
}
