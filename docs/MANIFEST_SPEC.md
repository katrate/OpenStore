# OpenStore Manifest Specification

Every project listed in OpenStore is described by **one file**:

```
submissions/<slug>.store.md
```

The file is Markdown with a YAML frontmatter block — GitHub renders it
beautifully when a maintainer reviews your PR, and the store parses it to build
the listing.

```markdown
---
name: Fuzzy Finder
github: https://github.com/junegunn/fzf
category: cli-tool
release:
  windows: y
  mac: y
  linux: y
  linux_formats: [tar.gz]
  android: n
  ios: n
---

Any markdown notes, rendered on GitHub and in the store.
```

**Machine-readable version of this spec:** [`schema/store-manifest.schema.json`](../schema/store-manifest.schema.json)
(the CI validator enforces exactly this schema — if it passes CI, the store can
parse your file).

---

## 1. File & id rules

| Rule | Value |
|---|---|
| Location | `submissions/` (top level, not nested) |
| Filename | `<slug>.store.md` |
| Slug / id | `^[a-z0-9]+(-[a-z0-9]+)*$` — lowercase letters, digits, single hyphens; no leading/trailing/double hyphens |
| Examples | `my-app.store.md` → id `my-app` ✅ · `My_App.store.md` ❌ · `my--app.store.md` ❌ |
| Encoding | UTF-8, `---` frontmatter starts on the first non-empty line |

The **id** is what the store uses in URLs, download counts and updates — pick a
good slug and never rename it later (renaming = losing download history).

`TEMPLATE.store.md` is a documentation file. CI validates its frontmatter but
skips the slug rule, and the store backend **never publishes it** (filenames
that fail the slug pattern are skipped).

## 2. Field reference

### Required

| Field | Type | Notes |
|---|---|---|
| `name` | string | Display name in the store. |
| `github` | string | Full repo URL: `https://github.com/<owner>/<repo>` (trailing slash ok, no query/fragment). |
| `category` | string | One of the built-ins below, or `custom:<your-type>`. |

### Categories

```
app          – end-user applications (desktop/mobile)
ai-skill     – AI agent skills/plugins (synced, not installed)
cli-tool     – command-line tools
tools        – other tools (GUI utilities, extensions, services…)
language     – programming languages / runtimes / DSLs
custom:<type>– anything else — you invent the type, e.g. custom:dataset, custom:font
```

### Optional

| Field | Type | Fallback when omitted |
|---|---|---|
| `logo` | image path or `https` URL | store shows the first screenshot, or a letter tile |
| `screenshots` | list of image paths / URLs | no gallery |
| `description` | **single-line** string | GitHub repo description |
| `readme` | **single-line** string | GitHub `README.md` (fetched automatically) |
| `tags` | list of strings | no tags (search still matches name/description) |
| `author` | string | GitHub repo owner |
| `release` | mapping (below) | **all platforms `n`** — listing-only / sync-only entry |

> **YAML subset limitation:** values must be single-line. Block scalars
> (`|`, `>`) are rejected by CI. For rich text use the markdown body below the
> frontmatter instead of `readme:`.

### `release` block — platform availability

```yaml
release:
  android: y        # or n
  windows: y
  mac: y
  ios: n
  linux: y
  linux_formats: [deb, appimage, tar.gz]   # only when linux: y
```

- **If you include `release`, all five platform flags are required.**
- `y` = the store shows an **Install/Update button** and pulls the matching
  asset from your repo's **latest GitHub Release** for the detected platform.
- `n` = no install button for that platform.
- `ios: y` = special case: iOS cannot sideload, so the button opens your
  repo / TestFlight link instead of downloading anything.
- `linux_formats` values (only meaningful when `linux: y`):
  `deb | rpm | appimage | flatpak | snap | tar.gz`
  - With `linux: y` and no `linux_formats`, CI warns (not fails): the store
    offers whatever Linux assets your release contains.
  - With `linux: n` + formats, CI warns that formats are ignored.
- **No `release` block at all** = listing-only entry — perfect for AI skills
  and other content users *sync* rather than install.

**How the store finds binaries:** it calls the GitHub *releases/latest* API for
your repo and matches asset filenames per platform
(`.exe`/`.msi` → Windows, `.dmg`/`.pkg` → macOS, `.apk` → Android,
`.deb`/`.rpm`/AppImage → Linux). Publish proper release assets and the buttons
just work — no extra configuration.

## 3. Images

- Store images **in this repo** under `submissions/assets/<slug>/…` and
  reference them repo-relative:
  ```yaml
  logo: submissions/assets/my-app/logo.png
  screenshots:
    - submissions/assets/my-app/shot-1.png
  ```
  CI checks that relative paths **exist** in the repo.
- `https://` URLs are allowed (external CDN) but are **not fetched/verified** by CI.
- Recommended: PNG / JPG / WebP, longest edge ≤ 1280 px (logo ≤ 512 px square).
  Other extensions produce a CI warning, not a failure.

## 4. Markdown body

Everything after the closing `---` is optional Markdown. It is:

- rendered by **GitHub** when a maintainer reviews your PR,
- shown in the store's **Notes** section.

If you skip the body *and* the `readme` field, the store falls back to your
repository's README.

## 5. What happens after you merge

```
PR merged → GitHub repo updated
   ↓  (GitHub Action pings the API on every merge)
scanner reads submissions/*.store.md
   → validates (same rules as CI)
   → fetches stars, description, README, latest release from GitHub
   → publishes to the store index
   ↓  (within seconds; an hourly scan acts as a fallback)
Your project appears in the store with fresh data
```

- **Update your listing** = edit the file → new PR → merged → next scan.
- **Remove it** = delete the file → new PR → the listing goes dark (its
  download history is kept).
- **Release updates** need no listing PR: publish a new GitHub Release and the
  store picks it up on the next scan — or push a `<slug>.update.yaml` PR to
  trigger an instant refresh (see section 9).

## 6. Validation

CI runs automatically on every PR (`.github/workflows/validate-submissions.yml`).
Run the exact same check locally before pushing:

```bash
node scripts/validate-submission.mjs --all            # every live submission
node scripts/validate-submission.mjs path/to/file.store.md
node scripts/validate-submission.mjs --all --json      # machine-readable
```

Exit code `0` = green, `1` = fix the reported errors.

## 7. Complete examples

Three filled examples live in [`docs/examples/`](../docs/examples/) — an app
with releases, an AI skill (sync-only), and a `custom:dataset` entry. One live
demo entry exists at [`submissions/example-fzf.store.md`](../submissions/example-fzf.store.md)
(removed before public launch).

Minimal listing-only entry (sync content, no install buttons):

```markdown
---
name: Regex Explainer Skill
github: https://github.com/acme/regex-explainer-skill
category: ai-skill
tags: [ai, regex, learning]
---

Explain any regex, one layer at a time.
```

Full entry with releases:

```markdown
---
name: Aurora Notes
github: https://github.com/acme/aurora-notes
category: app
logo: submissions/assets/aurora-notes/logo.png
screenshots:
  - submissions/assets/aurora-notes/shot-1.png
  - submissions/assets/aurora-notes/shot-2.png
description: Markdown notes with instant search.
tags: [notes, markdown, productivity]
author: acme
release:
  android: y
  windows: y
  mac: y
  ios: n
  linux: y
  linux_formats: [appimage, deb]
---
```

## 8. Contract notes (for backend/CI contributors)

These invariants keep the CI validator, the backend parser and the Flutter app
in sync — change them together:

1. Required root fields: `name`, `github`, `category`. `release` optional →
   defaulted to all-`n` by the backend (`parseRelease`).
2. If `release` is present, all five flags are mandatory (`y`/`n` only).
3. Unknown root fields are **rejected** by CI (`additionalProperties: false`);
   the backend parser ignores them leniently (CI is the gate).
4. `linux: y` without `linux_formats` = CI warning, backend accepts.
5. Backend skips non-listing files in `submissions/` via
   `isStoreFile()` (currently: `TEMPLATE.store.md`).
6. Slug regex identical in four places: schema, `scripts/validate-submission.mjs`,
   `backend/src/domain/manifest.ts` (`ID_RE`) and
   `backend/src/domain/update_file.ts` (`ID_RE`).
7. Relative asset paths resolve to
   `https://raw.githubusercontent.com/<STORE_REPO>/<branch>/<path>`.

## 9. Update files (`<slug>.update.yaml`)

A second, much smaller file type that triggers an **instant refresh** of one
existing listing:

```yaml
# submissions/<slug>.update.yaml
githubURL: https://github.com/owner/repo
type: new-release   # or: new-commit
```

| Field | Rules |
|---|---|
| filename | exactly `<slug>.update.yaml`, slug = same rules as section 1 |
| `githubURL` | required, full `https://github.com/owner/repo` URL, **must equal** the listing's `github` |
| `type` | required, `new-release` (latest GitHub Release tag) or `new-commit` (latest commit short SHA) |

Behavior:

- PRs touching **only** `.update.yaml` files are validated by CI and then
  **merged automatically** (`.github/workflows/auto-merge-update.yml`), with no
  maintainer review.
- After the merge the workflow calls `POST /api/v1/admin/scan {"id": "<slug>"}`
  (Bearer `ADMIN_TOKEN` = repo secret `SCAN_TOKEN`), which refreshes just that
  one item — 1–2 raw fetches instead of a full scan.
- The hourly full scan honors update files too: `type: new-commit` items keep
  their version sourced from the default branch's HEAD commit.
- An update file can never create a listing (the matching `<slug>.store.md`
  must already exist) and can never repoint one (`githubURL` mismatch = CI
  failure, runtime ignore).

Contract mirrors: `scripts/validate-submission.mjs` (`validateUpdateFile`) ↔
`backend/src/domain/update_file.ts` (`parseUpdateFile`) — change both together.
