---
# Example 3 of 3 — a custom category (custom:dataset) with no release block.
# Not live: lives in docs/examples/, never scanned by the store backend.
name: Metro Transit Dataset
github: https://github.com/open-data-labs/metro-transit-dataset
category: custom:dataset
description: Cleaned GTFS feeds and ridership time series for 40 metro systems, refreshed monthly.
tags: [dataset, transit, gtfs, open-data, csv]
author: open-data-labs
---

## Notes

A `custom:<type>` category is used when none of the built-in categories fit
(`app`, `ai-skill`, `cli-tool`, `tools`, `language`). Here the type is
`dataset`.

There is **no `release` block** at all — the store treats a manifest without
`release` as "all platforms `n`": a listing-only entry with no Install
buttons, refreshed from GitHub on every hourly scan.
