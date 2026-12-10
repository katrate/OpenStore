/* Minimal leveled logger - no dependencies, ISO timestamps, JSON in production. */
import { isProd } from "../config.js";

type Level = "debug" | "info" | "warn" | "error";

function write(level: Level, msg: string, extra?: Record<string, unknown>): void {
  if (level === "debug" && !isProd && process.env.DEBUG_LOGS !== "1") return;

  const entry = {
    time: new Date().toISOString(),
    level,
    msg,
    ...extra,
  };

  const line = isProd
    ? JSON.stringify(entry)
    : `${entry.time} [${level.toUpperCase()}] ${msg}${
        extra ? ` ${JSON.stringify(extra)}` : ""
      }`;

  if (level === "error") console.error(line);
  else if (level === "warn") console.warn(line);
  else console.log(line);
}

export const log = {
  debug: (msg: string, extra?: Record<string, unknown>) => write("debug", msg, extra),
  info: (msg: string, extra?: Record<string, unknown>) => write("info", msg, extra),
  warn: (msg: string, extra?: Record<string, unknown>) => write("warn", msg, extra),
  error: (msg: string, extra?: Record<string, unknown>) => write("error", msg, extra),
};
