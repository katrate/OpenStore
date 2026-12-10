---
# Example 1 of 3 — a mobile/desktop app with releases on every platform.
# Not live: lives in docs/examples/, never scanned by the store backend.
name: Aurora Notes
github: https://github.com/lumen-labs/aurora-notes
category: app
logo: https://raw.githubusercontent.com/lumen-labs/aurora-notes/main/assets/logo.png
screenshots:
  - https://raw.githubusercontent.com/lumen-labs/aurora-notes/main/assets/screenshot-editor.png
  - https://raw.githubusercontent.com/lumen-labs/aurora-notes/main/assets/screenshot-sync.png
description: Offline-first markdown notes with optional end-to-end sync, plugins and a distraction-free editor.
readme: "Aurora Notes is a free, offline-first markdown notes app for Android, Windows, macOS, Linux and iOS. Notes are plain files you own; sync and plugins are optional."
tags: [notes, markdown, productivity, offline, sync]
author: lumen-labs
release:
  android: y
  windows: y
  mac: y
  ios: y
  linux: y
  linux_formats: [appimage, flatpak, tar.gz]
---

## Notes

Aurora Notes keeps every note as a plain `.md` file on disk. Sync (when
enabled) is end-to-end encrypted, and plugins are plain JavaScript.

Install buttons in the store map to this repo's **latest GitHub Release**:

| Platform | Asset on the release |
|----------|----------------------|
| Android  | `aurora-notes-<ver>-android.apk` |
| Windows  | `aurora-notes-<ver>-windows.zip` |
| macOS    | `aurora-notes-<ver>-macos.tar.gz` |
| Linux    | `.AppImage`, `.flatpak`, `.tar.gz` |
| iOS      | TestFlight link (no direct asset) |
