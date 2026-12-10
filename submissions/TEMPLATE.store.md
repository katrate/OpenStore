---
# ============================================================
# OpenStore submission template
# ------------------------------------------------------------
# HOW TO USE
#   1. Copy this file to submissions/<your-slug>.store.md
#      (slug = lowercase letters, digits, single hyphens —
#       e.g. my-cool-app.store.md)
#   2. Replace the placeholder values below.
#   3. Delete any comment lines you don't need (lines starting
#      with # are ignored).
#   4. Open a pull request — CI validates this file automatically.
#
# This template is valid as-is, so CI stays green while you edit.
# See docs/MANIFEST_SPEC.md for the full field reference.
# ============================================================

name: My Project Name                        # REQUIRED — display name shown in the store
github: https://github.com/your-username/your-repo   # REQUIRED — https://github.com/<owner>/<repo>
category: app                                # REQUIRED — app | ai-skill | cli-tool | tools | language | custom:<your-type>

# Optional — logo shown in the store. Use a repo-relative path (the file
# must exist in this repo) or an https URL. Recommended: PNG/JPG/WebP,
# at most 1280px on the longest edge. Uncomment and point at your file:
# logo: submissions/assets/my-project-name/logo.png

# Optional — screenshots list. Same image rules as the logo.
# Uncomment the block below (replace the key and list together) to add:
# screenshots:
#   - submissions/assets/my-project-name/screenshot-1.png
#   - submissions/assets/my-project-name/screenshot-2.png

description: One-line summary shown in the store.   # optional — falls back to the GitHub repo description
readme: Longer summary shown on the project page — optional, falls back to the repo README.md.   # optional
tags: [example, template]                    # optional — free-form search tags (inline list or "- item" lines)
author: your-username                        # optional — falls back to the repo owner

# Optional — platform availability. Delete this whole block for a
# listing-only (sync-only) entry. If you keep it, all five platform
# flags are required.
release:
  android: y                                 # y = store offers the latest GitHub Release asset for this platform
  windows: y                                 # n = not offered (no Install button)
  mac: y
  ios: n                                     # y = listing shows source / TestFlight link only (no direct install)
  linux: y
  linux_formats: [deb, tar.gz]               # only when linux: y — deb | rpm | appimage | flatpak | snap | tar.gz
---

## Project notes (optional)

Everything below the closing `---` is Markdown. It is rendered as the
project's notes on GitHub and in the store. Write anything here:
usage examples, credits, links, screenshots in markdown.
