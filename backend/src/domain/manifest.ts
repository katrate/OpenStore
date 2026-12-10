import YAML from "yaml";
import type { Manifest, ReleaseFlags, Submission } from "./types.js";
import { env } from "../config.js";

const ID_RE = /^[a-z0-9]+(-[a-z0-9]+)*$/;
const GITHUB_URL_RE = /^https:\/\/github\.com\/[A-Za-z0-9_.-]+\/[A-Za-z0-9_.-]+\/?$/;
const YES_NO = new Set(["y", "n"]);
const KNOWN_CATEGORIES = new Set(["app", "ai-skill", "cli-tool", "tools", "language"]);

/** Files in submissions/ that are documentation, not store listings. */
const NON_LISTING_FILES = new Set(["template.store.md"]);

/** Whether a submissions/ file should be parsed into a store listing. */
export function isStoreFile(filename: string): boolean {
  const base = filename.split("/").pop() ?? filename;
  if (!base.toLowerCase().endsWith(".store.md")) return false;
  return !NON_LISTING_FILES.has(base.toLowerCase());
}

export class ManifestError extends Error {
  constructor(
    message: string,
    readonly field?: string,
  ) {
    super(message);
    this.name = "ManifestError";
  }
}

/** Extract the YAML frontmatter block (between the leading --- lines). */
export function extractFrontmatter(text: string): { frontmatter: string; body: string } {
  const normalized = text.replace(/^\uFEFF/, "").replace(/\r\n/g, "\n");
  if (!normalized.startsWith("---\n")) {
    throw new ManifestError("File must start with a '---' frontmatter block");
  }
  const end = normalized.indexOf("\n---", 4);
  if (end === -1) throw new ManifestError("Frontmatter block is not terminated with '---'");
  const frontmatter = normalized.slice(4, end);
  const rest = normalized.slice(end + 4);
  const body = rest.replace(/^-{3,}\s*\n?/, "").trim();
  return { frontmatter, body };
}

function requireString(raw: Record<string, unknown>, key: string): string {
  const value = raw[key];
  if (typeof value !== "string" || value.trim() === "") {
    throw new ManifestError(`Field '${key}' is required and must be a non-empty string`, key);
  }
  return value.trim();
}

function optionalString(raw: Record<string, unknown>, key: string): string | undefined {
  const value = raw[key];
  if (value === undefined || value === null) return undefined;
  if (typeof value !== "string") {
    throw new ManifestError(`Field '${key}' must be a string`, key);
  }
  return value.trim() || undefined;
}

function optionalStringList(raw: Record<string, unknown>, key: string): string[] | undefined {
  const value = raw[key];
  if (value === undefined || value === null) return undefined;
  if (!Array.isArray(value) || value.some((v) => typeof v !== "string")) {
    throw new ManifestError(`Field '${key}' must be a list of strings`, key);
  }
  return (value as string[]).map((v) => v.trim()).filter(Boolean);
}

function parseRelease(raw: unknown): ReleaseFlags {
  // Contract with schema/store-manifest.schema.json: when `release` is omitted,
  // every platform is treated as "n" (listing-only entry).
  if (raw === undefined || raw === null) {
    return { android: "n", windows: "n", mac: "n", ios: "n", linux: "n" };
  }
  if (typeof raw !== "object" || Array.isArray(raw)) {
    throw new ManifestError("Field 'release' must be a mapping of platform: y|n", "release");
  }
  const rel = raw as Record<string, unknown>;
  const flag = (key: keyof ReleaseFlags): "y" | "n" => {
    const value = rel[key];
    if (typeof value !== "string" || !YES_NO.has(value)) {
      throw new ManifestError(`release.${String(key)} must be 'y' or 'n'`, `release.${String(key)}`);
    }
    return value as "y" | "n";
  };

  const release: ReleaseFlags = {
    android: flag("android"),
    windows: flag("windows"),
    mac: flag("mac"),
    ios: flag("ios"),
    linux: flag("linux"),
  };

  const formats = rel.linux_formats;
  if (formats !== undefined) {
    if (!Array.isArray(formats) || formats.some((f) => typeof f !== "string")) {
      throw new ManifestError("release.linux_formats must be a list of strings", "release.linux_formats");
    }
    release.linux_formats = (formats as string[]).map((f) => f.trim()).filter(Boolean);
  }
  // linux: y without linux_formats is allowed (CI warns): the store offers
  // whatever Linux assets the GitHub Release contains.
  return release;
}

/** Resolve a repo-relative asset path to an absolute raw.githubusercontent URL. */
export function resolveAssetUrl(value: string, id: string): string {
  if (/^https?:\/\//i.test(value)) return value;
  const clean = value.replace(/^\.\//, "");
  if (!env.STORE_REPO) {
    throw new Error(
      `Cannot resolve repo-relative asset '${value}': STORE_REPO is not set (owner/repo of the submissions repository)`,
    );
  }
  const branch = encodeURIComponent(env.STORE_BRANCH);
  const repo = encodeURIComponent(env.STORE_REPO);
  // Convention: submissions/assets/<id>/... — also accept paths already starting at submissions/
  const path = clean.startsWith("submissions/")
    ? clean
    : `submissions/assets/${id}/${clean.replace(/^\/+/, "")}`;
  return `https://raw.githubusercontent.com/${env.STORE_REPO}/${branch}/${path}`;
}

/**
 * Parse and validate a <slug>.store.md file.
 * Mirrors schema/store-manifest.schema.json enforced by CI — keep both in sync.
 */
export function parseSubmission(filename: string, text: string): Submission {
  const base = filename.replace(/\.md$/i, "");
  if (!base.endsWith(".store")) {
    throw new ManifestError(`Filename must be '<slug>.store.md', got '${filename}'`);
  }
  const id = base.slice(0, -".store".length);
  if (!ID_RE.test(id)) {
    throw new ManifestError(
      `id '${id}' must be lowercase letters, digits and single hyphens (a-z, 0-9, -)`,
      "id",
    );
  }

  const { frontmatter, body } = extractFrontmatter(text);
  const parsed = YAML.parse(frontmatter);
  if (parsed === null || typeof parsed !== "object" || Array.isArray(parsed)) {
    throw new ManifestError("Frontmatter must be a YAML mapping");
  }
  const raw = parsed as Record<string, unknown>;

  const name = requireString(raw, "name");
  const github = requireString(raw, "github").replace(/\/+$/, "");
  if (!GITHUB_URL_RE.test(github)) {
    throw new ManifestError(
      "Field 'github' must be a full repository URL like https://github.com/owner/repo",
      "github",
    );
  }

  const category = requireString(raw, "category").toLowerCase();
  if (!KNOWN_CATEGORIES.has(category) && !category.startsWith("custom:")) {
    throw new ManifestError(
      `Unknown category '${category}'. Use app, ai-skill, cli-tool, tools, language, or custom:<your-type>`,
      "category",
    );
  }
  if (category === "custom:" || category === "custom") {
    throw new ManifestError("custom category needs a type, e.g. 'custom:dataset'", "category");
  }

  const release = parseRelease(raw.release);
  const logo = optionalString(raw, "logo");
  const screenshots = optionalStringList(raw, "screenshots") ?? [];
  const description = optionalString(raw, "description");
  const readmeOverride = optionalString(raw, "readme");
  const tags = optionalStringList(raw, "tags");
  const author = optionalString(raw, "author");

  const [, owner, repo] = new URL(github).pathname.split("/");
  if (!owner || !repo) {
    throw new ManifestError("Field 'github' must point to a repository", "github");
  }

  return {
    id,
    name,
    github,
    category,
    ...(logo !== undefined ? { logo } : {}),
    ...(description !== undefined ? { description } : {}),
    ...(readmeOverride !== undefined ? { readme: readmeOverride } : {}),
    ...(tags !== undefined ? { tags } : {}),
    ...(author !== undefined ? { author } : {}),
    release,
    body,
    githubOwner: owner,
    githubRepo: repo,
    logoUrl: logo !== undefined ? resolveAssetUrl(logo, id) : undefined,
    screenshotUrls: screenshots.map((s) => resolveAssetUrl(s, id)),
  };
}

/** Parse many files; returns successes plus per-file errors (never throws). */
export function parseSubmissions(
  files: Array<{ filename: string; content: string }>,
): { submissions: Submission[]; errors: Array<{ filename: string; error: string }> } {
  const submissions: Submission[] = [];
  const errors: Array<{ filename: string; error: string }> = [];
  const seen = new Set<string>();

  for (const file of files) {
    try {
      const sub = parseSubmission(file.filename, file.content);
      if (seen.has(sub.id)) {
        throw new ManifestError(`Duplicate id '${sub.id}'`);
      }
      seen.add(sub.id);
      submissions.push(sub);
    } catch (err) {
      errors.push({
        filename: file.filename,
        error: err instanceof Error ? err.message : String(err),
      });
    }
  }
  return { submissions, errors };
}
