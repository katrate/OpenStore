import YAML from "yaml";

const ID_RE = /^[a-z0-9]+(?:-[a-z0-9]+)*$/;
const GITHUB_URL_RE = /^https:\/\/github\.com\/[A-Za-z0-9_.-]+\/[A-Za-z0-9_.-]+\/?$/;
const UPDATE_EXT = ".update.yaml";

export const UPDATE_TYPES = ["new-release", "new-commit"] as const;
export type UpdateType = (typeof UPDATE_TYPES)[number];

export class UpdateFileError extends Error {
  constructor(
    message: string,
    readonly field?: string,
  ) {
    super(message);
    this.name = "UpdateFileError";
  }
}

/** Parsed `<slug>.update.yaml`: an instant-refresh request for one listing. */
export interface UpdateFile {
  /** Must match the `<slug>` of an existing `<slug>.store.md`. */
  slug: string;
  /** Must equal the manifest's `github` URL (safety cross-check). */
  githubURL: string;
  /** Version source: latest GitHub Release or latest commit. */
  type: UpdateType;
}

/** Whether a submissions/ file is an update trigger file. */
export function isUpdateFile(filename: string): boolean {
  const base = filename.split("/").pop() ?? filename;
  return base.toLowerCase().endsWith(UPDATE_EXT);
}

/**
 * Parse and validate a `<slug>.update.yaml` file.
 *
 * Contract mirrored by scripts/validate-submission.mjs — keep both in sync.
 */
export function parseUpdateFile(filename: string, text: string): UpdateFile {
  const base = filename.toLowerCase().endsWith(UPDATE_EXT)
    ? filename.slice(0, -UPDATE_EXT.length)
    : null;
  if (base === null) {
    throw new UpdateFileError(`Filename must be '<slug>${UPDATE_EXT}', got '${filename}'`);
  }
  const slug = base;
  if (!ID_RE.test(slug)) {
    throw new UpdateFileError(
      `slug '${slug}' must be lowercase letters, digits and single hyphens (a-z, 0, -)`,
      "slug",
    );
  }

  let raw: unknown;
  try {
    raw = YAML.parse(text);
  } catch (err) {
    throw new UpdateFileError(`invalid YAML: ${err instanceof Error ? err.message : String(err)}`);
  }
  if (raw === null || typeof raw !== "object" || Array.isArray(raw)) {
    throw new UpdateFileError("file must be a YAML mapping of githubURL + type");
  }
  const data = raw as Record<string, unknown>;

  const githubURL = data.githubURL;
  if (typeof githubURL !== "string" || githubURL.trim() === "") {
    throw new UpdateFileError("Field 'githubURL' is required and must be a repository URL", "githubURL");
  }
  const github = githubURL.trim().replace(/\/+$/, "");
  if (!GITHUB_URL_RE.test(github)) {
    throw new UpdateFileError(
      "Field 'githubURL' must be a full repository URL like https://github.com/owner/repo",
      "githubURL",
    );
  }

  const type = data.type;
  if (typeof type !== "string" || !(UPDATE_TYPES as readonly string[]).includes(type.trim())) {
    throw new UpdateFileError(
      `Field 'type' must be one of: ${UPDATE_TYPES.join(" | ")}`,
      "type",
    );
  }

  return { slug, githubURL: github, type: type.trim() as UpdateType };
}
