import { afterEach, describe, expect, it, vi } from "vitest";
import request from "supertest";
import type { Express } from "express";

const { runScanMock, refreshItemMock, ItemNotFoundErrorMock } = vi.hoisted(() => ({
  runScanMock: vi.fn(),
  refreshItemMock: vi.fn(),
  ItemNotFoundErrorMock: class ItemNotFoundError extends Error {},
}));

vi.mock("../src/services/scanner.js", () => ({
  runScan: runScanMock,
  refreshItem: refreshItemMock,
  startScanner: vi.fn(),
  ItemNotFoundError: ItemNotFoundErrorMock,
}));

/** Re-import the app with a fresh config so ADMIN_TOKEN changes take effect. */
async function appWithToken(token: string | undefined): Promise<Express> {
  vi.resetModules();
  if (token === undefined) {
    delete process.env.ADMIN_TOKEN;
  } else {
    process.env.ADMIN_TOKEN = token;
  }
  const { createApp } = await import("../src/app.js");
  return createApp();
}

afterEach(() => {
  runScanMock.mockReset();
  refreshItemMock.mockReset();
  delete process.env.ADMIN_TOKEN;
});

describe("POST /api/v1/admin/scan", () => {
  it("is disabled (404) when ADMIN_TOKEN is not configured", async () => {
    const app = await appWithToken(undefined);
    const res = await request(app).post("/api/v1/admin/scan");
    expect(res.status).toBe(404);
    expect(res.body.success).toBe(false);
    expect(runScanMock).not.toHaveBeenCalled();
  });

  it("rejects a missing or wrong bearer token with 401", async () => {
    const app = await appWithToken("correct-horse");

    const missing = await request(app).post("/api/v1/admin/scan");
    expect(missing.status).toBe(401);

    const wrong = await request(app)
      .post("/api/v1/admin/scan")
      .set("Authorization", "Bearer wrong-token");
    expect(wrong.status).toBe(401);
    expect(wrong.body.success).toBe(false);

    expect(runScanMock).not.toHaveBeenCalled();
  });

  it("runs a scan and returns the summary with a valid token", async () => {
    const app = await appWithToken("correct-horse");
    runScanMock.mockResolvedValue({
      scanned: 2,
      updated: 2,
      failed: 0,
      deactivated: 0,
      errors: [],
    });

    const res = await request(app)
      .post("/api/v1/admin/scan")
      .set("Authorization", "Bearer correct-horse");

    expect(res.status).toBe(200);
    expect(res.body.success).toBe(true);
    expect(res.body.data).toEqual({
      scanned: 2,
      updated: 2,
      failed: 0,
      deactivated: 0,
      errors: [],
    });
    expect(runScanMock).toHaveBeenCalledTimes(1);
  });

  it("returns 500 when the scan itself fails", async () => {
    const app = await appWithToken("correct-horse");
    runScanMock.mockRejectedValue(new Error("github exploded"));

    const res = await request(app)
      .post("/api/v1/admin/scan")
      .set("Authorization", "Bearer correct-horse");

    expect(res.status).toBe(500);
    expect(res.body.success).toBe(false);
  });

  it("rejects a malformed id with 400 before touching anything", async () => {
    const app = await appWithToken("correct-horse");

    for (const id of ["../evil", "UPPER", "a b", ""]) {
      const res = await request(app)
        .post("/api/v1/admin/scan")
        .set("Authorization", "Bearer correct-horse")
        .send({ id });
      expect(res.status, `id=${JSON.stringify(id)}`).toBe(400);
    }
    expect(refreshItemMock).not.toHaveBeenCalled();
    expect(runScanMock).not.toHaveBeenCalled();
  });

  it("refreshes a single item when id is provided", async () => {
    const app = await appWithToken("correct-horse");
    refreshItemMock.mockResolvedValue({
      scanned: 1,
      updated: 1,
      failed: 0,
      deactivated: 0,
      errors: [],
    });

    const res = await request(app)
      .post("/api/v1/admin/scan")
      .set("Authorization", "Bearer correct-horse")
      .send({ id: "my-app" });

    expect(res.status).toBe(200);
    expect(res.body.data.updated).toBe(1);
    expect(refreshItemMock).toHaveBeenCalledWith("my-app");
    expect(runScanMock).not.toHaveBeenCalled();
  });

  it("maps ItemNotFoundError to 404", async () => {
    const app = await appWithToken("correct-horse");
    refreshItemMock.mockRejectedValue(new ItemNotFoundErrorMock("nope"));

    const res = await request(app)
      .post("/api/v1/admin/scan")
      .set("Authorization", "Bearer correct-horse")
      .send({ id: "nope" });

    expect(res.status).toBe(404);
    expect(res.body.error).toContain("nope");
  });
});
