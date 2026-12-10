import type { ItemDetail, ItemRow, ListingItem } from "./types.js";

/** DB row → public listing DTO (what the Flutter home cards consume). */
export function toListing(row: ItemRow): ListingItem {
  return {
    id: row.id,
    name: row.name,
    github: row.github_url,
    category: row.category,
    logo: row.logo,
    screenshots: row.screenshots ?? [],
    description: row.description,
    tags: row.tags ?? [],
    author: row.author,
    stars: row.stars,
    downloadCount: row.download_count,
    latestVersion: row.latest_version,
    latestReleaseAt: row.latest_release_at,
    release: row.release_flags,
  };
}

/** DB row → detail DTO (adds readme + markdown body for the detail screen). */
export function toDetail(row: ItemRow): ItemDetail {
  return {
    ...toListing(row),
    readme: row.readme,
    readmeSource: row.readme_source,
    body: row.body ?? "",
    firstSeenAt: row.first_seen_at,
    lastSyncedAt: row.last_synced_at,
  };
}
