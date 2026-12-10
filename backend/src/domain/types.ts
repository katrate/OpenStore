/** Store categories. `custom:<anything>` is allowed. */
export type Category = "app" | "ai-skill" | "cli-tool" | "tools" | "language" | `custom:${string}`;

export type YesNo = "y" | "n";

export interface ReleaseFlags {
  android: YesNo;
  windows: YesNo;
  mac: YesNo;
  ios: YesNo;
  linux: YesNo;
  /** Only meaningful when linux is "y" */
  linux_formats?: string[];
}

/** Parsed frontmatter of a <slug>.store.md submission. */
export interface Manifest {
  name: string;
  github: string;
  category: string;
  logo?: string;
  screenshots?: string[];
  description?: string;
  readme?: string;
  tags?: string[];
  author?: string;
  release: ReleaseFlags;
}

/** A manifest after asset-path resolution and id attachment. */
export interface Submission extends Manifest {
  /** filename minus .store.md */
  id: string;
  /** markdown body after the frontmatter */
  body: string;
  /** owner/repo parsed from the github URL */
  githubOwner: string;
  githubRepo: string;
  /** absolute URLs for assets that were repo-relative */
  logoUrl?: string;
  screenshotUrls: string[];
}

/** Row shape of the `items` table (camelCased at the edge). */
export interface ItemRow {
  id: string;
  name: string;
  github_url: string;
  github_owner: string;
  github_repo: string;
  category: string;
  logo: string | null;
  screenshots: string[];
  description: string | null;
  readme: string | null;
  readme_source: "manifest" | "repo";
  tags: string[];
  author: string | null;
  release_flags: ReleaseFlags;
  stars: number;
  latest_version: string | null;
  latest_release_at: string | null;
  download_count: number;
  first_seen_at: string;
  last_synced_at: string;
  /** markdown body of the .store.md (empty when none) */
  body: string;
}

/** Public DTO returned to the Flutter app. */
export interface ListingItem {
  id: string;
  name: string;
  github: string;
  category: string;
  logo: string | null;
  screenshots: string[];
  description: string | null;
  tags: string[];
  author: string | null;
  stars: number;
  downloadCount: number;
  latestVersion: string | null;
  latestReleaseAt: string | null;
  release: ReleaseFlags;
}

export interface ItemDetail extends ListingItem {
  readme: string | null;
  readmeSource: "manifest" | "repo";
  body: string;
  firstSeenAt: string;
  lastSyncedAt: string;
}

export type Platform = "android" | "windows" | "macos" | "linux" | "ios";
