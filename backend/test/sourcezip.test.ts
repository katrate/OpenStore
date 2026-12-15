import { afterEach, describe, expect, it, vi } from "vitest";
import request from "supertest";

const { queryMock } = vi.hoisted(() => ({ queryMock: vi.fn() }));

vi.mock("../src/db/pool.js", () => ({
  query: queryMock,
  getPool: vi.fn(),
  closePool: vi.fn(),
}));

import { createApp } from "../src/app.js";

describe("GET /api/v1/items/:id/source.zip", () => {
  afterEach(() => queryMock.mockReset());

  it("redirects to the GitHub source archive for an active item", async () => {
    queryMock.mockResolvedValue([{ github_owner: "junegunn", github_repo: "fzf" }]);
    const res = await request(createApp()).get("/api/v1/items/fzf/source.zip");
    expect(res.status).toBe(302);
    expect(res.headers.location).toBe("https://github.com/junegunn/fzf/archive/HEAD.zip");
  });

  it("returns 404 for unknown or inactive items", async () => {
    queryMock.mockResolvedValue([]);
    const res = await request(createApp()).get("/api/v1/items/nope/source.zip");
    expect(res.status).toBe(404);
    expect(res.body.success).toBe(false);
  });

  it("returns 500 when the lookup fails", async () => {
    queryMock.mockRejectedValue(new Error("db down"));
    const res = await request(createApp()).get("/api/v1/items/fzf/source.zip");
    expect(res.status).toBe(500);
    expect(res.body.success).toBe(false);
  });
});
