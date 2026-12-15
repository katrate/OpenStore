import { mkdtemp, rm, writeFile } from "node:fs/promises";
import { tmpdir } from "node:os";
import path from "node:path";
import { afterAll, afterEach, beforeAll, describe, expect, it, vi } from "vitest";

const { queryMock, getRepoMock, getLatestReleaseMock, getReadmeMock, getLatestCommitMock } =
  vi.hoisted(() => ({
    queryMock: vi.fn(),
    getRepoMock: vi.fn(),
    getLatestReleaseMock: vi.fn(),
    getReadmeMock: vi.fn(),
    getLatestCommitMock: vi.fn(),
  }));

vi.mock("../src/db/pool.js", () => ({
  query: queryMock,
  getPool: vi.fn(),
  closePool: vi.fn(),
}));

vi.mock("../src/services/github.js", () => {
  class GitHubError extends Error {
    constructor(
      message: string,
      readonly status: number,
    ) {
      super(message);
      this.name = "GitHubError";
    }
  }
  return {
    GitHubError,
    getRepo: getRepoMock,
    getLatestRelease: getLatestReleaseMock,
    getReadme: getReadmeMock,
    getLatestCommit: getLatestCommitMock,
  };
});

import { parseUpdateFile, UpdateFileError } from "../src/domain/update_file.js";

const MANIFEST = `---
name: My App
github: https://github.com/owner/repo
category: app
---
Body notes.
`;

let fixtureDir: string;

/** Re-import scanner + submissions with SUBMISSIONS_DIR pointing at fixtures. */
async function loadModules() {
  vi.resetModules();
  process.env.SUBMISSIONS_DIR = fixtureDir;
  const scanner = await import("../src/services/scanner.js");
  const submissions = await import("../src/services/submissions.js");
  return { ...scanner, ...submissions };
}

beforeAll(async () => {
  fixtureDir = await mkdtemp(path.join(tmpdir(), "openstore-updates-"));
  await writeFile(path.join(fixtureDir, "my-app.store.md"), MANIFEST);
  await writeFile(
    path.join(fixtureDir, "my-app.update.yaml"),
    "githubURL: https://github.com/owner/repo\ntype: new-commit\n",
  );
  await writeFile(path.join(fixtureDir, "release-app.store.md"), MANIFEST);
  await writeFile(
    path.join(fixtureDir, "release-app.update.yaml"),
    "githubURL: https://github.com/owner/repo\ntype: new-release\n",
  );
  await writeFile(path.join(fixtureDir, "mismatch.store.md"), MANIFEST);
  await writeFile(
    path.join(fixtureDir, "mismatch.update.yaml"),
    "githubURL: https://github.com/other/repo\ntype: new-commit\n",
  );
});

afterAll(async () => {
  await rm(fixtureDir, { recursive: true, force: true });
});

afterEach(() => {
  queryMock.mockReset();
  getRepoMock.mockReset();
  getLatestReleaseMock.mockReset();
  getReadmeMock.mockReset();
  getLatestCommitMock.mockReset();
  delete process.env.SUBMISSIONS_DIR;
});

function mockGithubSuccess() {
  getRepoMock.mockResolvedValue({
    full_name: "owner/repo",
    html_url: "https://github.com/owner/repo",
    description: "Original description",
    stargazers_count: 42,
    owner: { login: "owner" },
    default_branch: "main",
  });
  getReadmeMock.mockResolvedValue("# Readme body");
  getLatestReleaseMock.mockResolvedValue({
    tag_name: "v2.0.0",
    name: "v2.0.0",
    published_at: "2026-01-01T00:00:00.000Z",
    html_url: "https://github.com/owner/repo/releases/v2.0.0",
    assets: [],
  });
  getLatestCommitMock.mockResolvedValue({
    sha: "abcdef1234567890",
    shortSha: "abcdef1",
    committedAt: "2026-02-02T00:00:00.000Z",
  });
  queryMock.mockResolvedValue([]);
}

describe("parseUpdateFile", () => {
  it("parses a valid update file and normalizes the URL", () => {
    const parsed = parseUpdateFile(
      "my-app.update.yaml",
      "githubURL: https://github.com/owner/repo/\ntype: new-commit\n",
    );
    expect(parsed).toEqual({
      slug: "my-app",
      githubURL: "https://github.com/owner/repo",
      type: "new-commit",
    });
  });

  it("rejects a missing githubURL", () => {
    expect(() => parseUpdateFile("my-app.update.yaml", "type: new-release\n")).toThrow(
      UpdateFileError,
    );
    expect(() => parseUpdateFile("my-app.update.yaml", "type: new-release\n")).toThrow(/githubURL/);
  });

  it("rejects an unknown type", () => {
    expect(() =>
      parseUpdateFile("my-app.update.yaml", "githubURL: https://github.com/o/r\ntype: nightly\n"),
    ).toThrow(/new-release \| new-commit/);
  });

  it("rejects non-repository URLs", () => {
    expect(() =>
      parseUpdateFile("my-app.update.yaml", "githubURL: https://gitlab.com/o/r\ntype: new-release\n"),
    ).toThrow(/github\.com/);
  });

  it("rejects bad filenames and non-mapping YAML", () => {
    expect(() => parseUpdateFile("my-app.yaml", "type: new-release\n")).toThrow(/<slug>\.update\.yaml/);
    expect(() => parseUpdateFile("My_App.update.yaml", "type: new-release\n")).toThrow(/slug/);
    expect(() => parseUpdateFile("my-app.update.yaml", "- just\n- a\n- list\n")).toThrow(/mapping/);
  });
});

describe("loadUpdates (local mode)", () => {
  it("loads every update file into a slug-keyed map", async () => {
    const { loadUpdates } = await loadModules();
    const { updates, errors } = await loadUpdates();
    expect(errors).toEqual([]);
    expect([...updates.keys()].sort()).toEqual(["mismatch", "my-app", "release-app"]);
    expect(updates.get("my-app")).toEqual({
      slug: "my-app",
      githubURL: "https://github.com/owner/repo",
      type: "new-commit",
    });
  });
});

describe("refreshItem", () => {
  it("refreshes one listing using the latest commit as version (new-commit)", async () => {
    mockGithubSuccess();
    const { refreshItem } = await loadModules();

    const summary = await refreshItem("my-app");
    expect(summary).toMatchObject({ scanned: 1, updated: 1, failed: 0 });

    expect(getLatestCommitMock).toHaveBeenCalledWith("owner", "repo");
    expect(getLatestReleaseMock).not.toHaveBeenCalled();

    const params = queryMock.mock.calls[0][1] as unknown[];
    expect(params[0]).toBe("my-app");
    expect(params[15]).toBe("abcdef1"); // latest_version = short SHA
    expect(params[16]).toBe("2026-02-02T00:00:00.000Z"); // latest_release_at = commit date
  });

  it("refreshes one listing using the latest release (new-release)", async () => {
    mockGithubSuccess();
    const { refreshItem } = await loadModules();

    const summary = await refreshItem("release-app");
    expect(summary).toMatchObject({ scanned: 1, updated: 1, failed: 0 });

    expect(getLatestReleaseMock).toHaveBeenCalledWith("owner", "repo");
    expect(getLatestCommitMock).not.toHaveBeenCalled();

    const params = queryMock.mock.calls[0][1] as unknown[];
    expect(params[15]).toBe("v2.0.0");
    expect(params[16]).toBe("2026-01-01T00:00:00.000Z");
  });

  it("ignores an update file whose githubURL does not match the manifest", async () => {
    mockGithubSuccess();
    const { refreshItem } = await loadModules();

    const summary = await refreshItem("mismatch");
    expect(summary).toMatchObject({ scanned: 1, updated: 1 });

    // Update ignored → default version source (release) is used.
    expect(getLatestReleaseMock).toHaveBeenCalled();
    expect(getLatestCommitMock).not.toHaveBeenCalled();
    const params = queryMock.mock.calls[0][1] as unknown[];
    expect(params[15]).toBe("v2.0.0");
  });

  it("throws ItemNotFoundError for an unknown slug", async () => {
    const { refreshItem, ItemNotFoundError } = await loadModules();
    await expect(refreshItem("does-not-exist")).rejects.toBeInstanceOf(ItemNotFoundError);
    expect(queryMock).not.toHaveBeenCalled();
  });

  it("rejects path-traversal slugs before touching the filesystem", async () => {
    const { refreshItem } = await loadModules();
    await expect(refreshItem("../secret")).rejects.toThrow(/invalid slug/);
  });

  it("returns a failed summary when the manifest itself is invalid", async () => {
    mockGithubSuccess();
    await writeFile(path.join(fixtureDir, "broken.store.md"), "not a manifest at all\n");
    const { refreshItem } = await loadModules();

    const summary = await refreshItem("broken");
    expect(summary).toMatchObject({ scanned: 1, updated: 0, failed: 1 });
    expect(summary.errors[0]?.error).toMatch(/frontmatter/i);
    expect(queryMock).not.toHaveBeenCalled();
  });
});
