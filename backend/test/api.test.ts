import { describe, expect, it } from "vitest";
import request from "supertest";
import { createApp } from "../src/app.js";

describe("API envelope", () => {
  const app = createApp();

  it("GET / returns a success envelope", async () => {
    const res = await request(app).get("/");
    expect(res.status).toBe(200);
    expect(res.body.success).toBe(true);
    expect(res.body.data.name).toBe("OpenStore API");
  });

  it("GET /api/v1/unknown route returns 404 envelope", async () => {
    const res = await request(app).get("/api/v1/nope");
    expect(res.status).toBe(404);
    expect(res.body).toEqual({ success: false, error: "Not found" });
  });

  it("POST /api/v1/download validates the body without touching the DB", async () => {
    const app2 = createApp();
    const missing = await request(app2).post("/api/v1/download").send({});
    expect(missing.status).toBe(400);
    expect(missing.body.success).toBe(false);

    const badPlatform = await request(app2)
      .post("/api/v1/download")
      .send({ itemId: "fzf", platform: "amiga" });
    expect(badPlatform.status).toBe(400);
    expect(badPlatform.body.error).toMatch(/platform must be one of/);
  });

  it("mounts discovery routes at their top-level paths (not nested twice)", async () => {
    // Without a database these answer 500/503 - the point is they are NOT 404,
    // i.e. /api/v1/trending maps to the trending handler.
    for (const path of ["/api/v1/trending", "/api/v1/new", "/api/v1/top-downloads"]) {
      const res = await request(app).get(path);
      expect(res.status, `${path} should exist`).not.toBe(404);
    }
    const category = await request(app).get("/api/v1/category/app");
    expect(category.status).not.toBe(404);
  });

  it("health reports db state (503 without a database in tests)", async () => {
    const res = await request(app).get("/api/v1/health");
    expect([200, 503]).toContain(res.status);
    expect(res.body.data).toHaveProperty("db");
  });
});
