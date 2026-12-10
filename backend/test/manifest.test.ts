import { describe, expect, it } from "vitest";
import {
  extractFrontmatter,
  isStoreFile,
  ManifestError,
  parseSubmission,
  parseSubmissions,
  resolveAssetUrl,
} from "../src/domain/manifest.js";

const VALID = `---
name: Fuzzy Finder
github: https://github.com/junegunn/fzf
category: cli-tool
logo: logo.png
screenshots:
  - shots/one.png
  - https://cdn.example.com/two.png
description: Command-line fuzzy finder
tags: [cli, search]
author: junegunn
release:
  android: n
  windows: y
  mac: y
  ios: n
  linux: y
  linux_formats: [deb, tar.gz]
---

Fzf is a general-purpose command-line fuzzy finder.
`;

describe("parseSubmission", () => {
  it("parses a fully-populated manifest", () => {
    const sub = parseSubmission("fzf.store.md", VALID);

    expect(sub.id).toBe("fzf");
    expect(sub.name).toBe("Fuzzy Finder");
    expect(sub.category).toBe("cli-tool");
    expect(sub.release).toEqual({
      android: "n",
      windows: "y",
      mac: "y",
      ios: "n",
      linux: "y",
      linux_formats: ["deb", "tar.gz"],
    });
    expect(sub.githubOwner).toBe("junegunn");
    expect(sub.githubRepo).toBe("fzf");
    expect(sub.tags).toEqual(["cli", "search"]);
    expect(sub.body).toContain("general-purpose");
    // repo-relative assets become absolute raw.githubusercontent URLs
    expect(sub.logoUrl).toBe(
      "https://raw.githubusercontent.com/example/OpenStore/main/submissions/assets/fzf/logo.png",
    );
    expect(sub.screenshotUrls).toEqual([
      "https://raw.githubusercontent.com/example/OpenStore/main/submissions/assets/fzf/shots/one.png",
      "https://cdn.example.com/two.png",
    ]);
  });

  it("works with only required fields (README/description fall back to the repo)", () => {
    const minimal = `---
name: Minimal Tool
github: https://github.com/acme/tool
category: app
release:
  android: y
  windows: n
  mac: n
  ios: n
  linux: n
---
`;
    const sub = parseSubmission("minimal-tool.store.md", minimal);

    expect(sub.id).toBe("minimal-tool");
    expect(sub.description).toBeUndefined();
    expect(sub.readme).toBeUndefined();
    expect(sub.logoUrl).toBeUndefined();
    expect(sub.screenshotUrls).toEqual([]);
    expect(sub.body).toBe("");
  });

  it("accepts custom:<type> categories", () => {
    const sub = parseSubmission(
      "my-dataset.store.md",
      VALID.replace("category: cli-tool", "category: custom:dataset"),
    );
    expect(sub.category).toBe("custom:dataset");
  });

  it("rejects a missing required field", () => {
    const bad = VALID.replace(/name: .*\n/, "");
    expect(() => parseSubmission("fzf.store.md", bad)).toThrowError(ManifestError);
    expect(() => parseSubmission("fzf.store.md", bad)).toThrowError(/'name' is required/);
  });

  it("rejects unknown categories", () => {
    const bad = VALID.replace("category: cli-tool", "category: widget");
    expect(() => parseSubmission("fzf.store.md", bad)).toThrowError(/Unknown category 'widget'/);
  });

  it("treats an omitted release block as listing-only (all platforms n)", () => {
    const listingOnly = `---
name: Listing Only
github: https://github.com/acme/thing
category: app
---
`;
    const sub = parseSubmission("listing-only.store.md", listingOnly);
    expect(sub.release).toEqual({
      android: "n",
      windows: "n",
      mac: "n",
      ios: "n",
      linux: "n",
    });
  });

  it("allows linux: y without linux_formats (store offers whatever the release ships)", () => {
    const noFormats = VALID.replace("  linux_formats: [deb, tar.gz]\n", "");
    const sub = parseSubmission("fzf.store.md", noFormats);
    expect(sub.release.linux).toBe("y");
    expect(sub.release.linux_formats).toBeUndefined();
  });

  it("rejects release flags that are not y/n", () => {
    const bad = VALID.replace("windows: y", "windows: yes");
    expect(() => parseSubmission("fzf.store.md", bad)).toThrowError(/release\.windows/);
  });

  it("rejects a non-GitHub URL", () => {
    const bad = VALID.replace("https://github.com/junegunn/fzf", "https://gitlab.com/x/y");
    expect(() => parseSubmission("fzf.store.md", bad)).toThrowError(/full repository URL/);
  });

  it("rejects bad filenames and slugs", () => {
    expect(() => parseSubmission("fzf.md", VALID)).toThrowError(/<slug>\.store\.md/);
    expect(() => parseSubmission("My_Tool.store.md", VALID)).toThrowError(/lowercase letters/);
    expect(() => parseSubmission("-bad-slug.store.md", VALID)).toThrowError(/lowercase letters/);
  });

  it("rejects frontmatter that never terminates", () => {
    expect(() => parseSubmission("x.store.md", "---\nname: X\n")).toThrowError(/not terminated/);
  });
});

describe("parseSubmissions", () => {
  it("collects errors instead of throwing", () => {
    const good = { filename: "ok-tool.store.md", content: VALID };
    const bad = { filename: "broken.store.md", content: "---\nname: X\n" };
    const result = parseSubmissions([good, bad]);

    expect(result.submissions).toHaveLength(1);
    expect(result.errors).toHaveLength(1);
    expect(result.errors[0]?.filename).toBe("broken.store.md");
  });

  it("flags duplicate ids", () => {
    const a = { filename: "same.store.md", content: VALID };
    const b = { filename: "same.store.md", content: VALID };
    const result = parseSubmissions([a, b]);
    expect(result.errors[0]?.error).toMatch(/Duplicate id/);
  });
});

describe("extractFrontmatter", () => {
  it("separates frontmatter from markdown body", () => {
    const { frontmatter, body } = extractFrontmatter(VALID);
    expect(frontmatter).toContain("name: Fuzzy Finder");
    expect(body).toBe("Fzf is a general-purpose command-line fuzzy finder.");
  });
});

describe("isStoreFile", () => {
  it("accepts real listings and skips the TEMPLATE doc", () => {
    expect(isStoreFile("my-tool.store.md")).toBe(true);
    expect(isStoreFile("TEMPLATE.store.md")).toBe(false); // doc-only file, never published
    expect(isStoreFile("template.store.md")).toBe(false);
    expect(isStoreFile("README.md")).toBe(false);
    expect(isStoreFile("notes.txt")).toBe(false);
  });
});

describe("resolveAssetUrl", () => {
  it("passes through absolute URLs", () => {
    expect(resolveAssetUrl("https://img.example.com/a.png", "x")).toBe(
      "https://img.example.com/a.png",
    );
  });

  it("prefixes submissions/ paths unchanged", () => {
    expect(resolveAssetUrl("submissions/assets/x/logo.png", "x")).toBe(
      "https://raw.githubusercontent.com/example/OpenStore/main/submissions/assets/x/logo.png",
    );
  });
});
