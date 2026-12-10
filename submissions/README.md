<!--
  MAINTAINER NOTE: submissions/example-fzf.store.md is a pipeline demo entry.
  DELETE IT BEFORE PUBLIC LAUNCH (single PR: delete the file).
-->

# Publish your project on OpenStore

You do **not** need to know Git or run anything on your computer. Everything
happens in your browser with a free [GitHub](https://github.com) account. It
takes about 5 minutes.

Your project goes live in the store **within ~1 hour** of your pull request
being merged.

---

## Step 1 — Fork this repository

1. Open the OpenStore repository on GitHub.
2. Click the **Fork** button (top right).
3. Keep "Copy the `main` branch only" checked → **Create fork**.

You now have your own copy at `github.com/<your-username>/OpenStore`.

## Step 2 — Create your listing file

1. Inside **your** fork, navigate to the `submissions/` folder.
2. Open `TEMPLATE.store.md` and copy **all** of its contents
   (click the raw view, select all, copy).
3. In `submissions/`, click **Add file → Create new file**.
4. Name the file exactly:

   ```
   your-project-slug.store.md
   ```

   Use lowercase letters, digits and single hyphens — `awesome-tool.store.md`
   ✅ · `My_Tool.store.md` ❌. This name becomes your permanent store id.

5. Paste the template and replace the placeholder values:

   ```yaml
   name: Awesome Tool
   github: https://github.com/your-username/awesome-tool
   category: cli-tool
   tags: [cli, productivity]
   release:
     android: n
     windows: y
     mac: y
     ios: n
     linux: y
     linux_formats: [deb, appimage]
   ```

6. Scroll down, write a short commit message (e.g. `add awesome-tool`),
   click **Commit changes**.

Full field reference: [`docs/MANIFEST_SPEC.md`](../docs/MANIFEST_SPEC.md).

## Step 3 — Open the pull request

1. On your fork's page you'll see a yellow banner: **"Compare & pull request"**
   → click it.
2. If you don't see it: **Pull requests → New pull request** (base repo is the
   official OpenStore repo, compare is your fork).
3. Click **Create pull request**. That's it — this *is* the submission.

## Step 4 — Wait for the check

- A few seconds after opening the PR, the **validate-submissions** check runs
  automatically.
- Green ✅ → you're done, a maintainer will review and merge.
- Red ❌ → click **Details** next to the failed check. The message tells you
  exactly which field to fix (e.g. `category: "widget" does not satisfy any
  allowed form`). Edit your file in the PR (pencil icon) and commit again —
  the check re-runs by itself.

## Step 5 — You're live

Once merged, the store's hourly scan picks up your file, pulls stars,
description, README and your latest GitHub Release from your repo, and
publishes the listing. Check back in the store within the hour.

---

## Keeping your listing fresh

| You want to… | Do this |
|---|---|
| Change name/description/screenshots | Edit your `.store.md` in the fork (pencil icon) → **Propose changes** → new PR |
| Publish a new app version | Create a **GitHub Release** in your repo — no PR needed, the store's Install/Update buttons pick it up on the next scan |
| Add a logo/screenshots | Commit images under `submissions/assets/<slug>/` in your fork, reference them in the manifest, PR as usual |
| Remove your project | Delete your `.store.md` → PR |

## How install buttons work

Set `y` for a platform in the `release` block and the store serves the newest
matching asset from your repo's **latest GitHub Release**:

| Platform | Assets it looks for |
|---|---|
| Windows | `.exe`, `.msi`, `.zip` |
| macOS | `.dmg`, `.pkg` |
| Android | `.apk` |
| Linux | `.deb`, `.rpm`, AppImage, `.snap`, `.flatpak`, `.tar.gz` |
| iOS | always "open source / TestFlight" (iOS can't sideload) |

No release published → no Install button, even with `y` flags. Listing-only
entries (AI skills, datasets…) simply omit the `release` block and users
**sync** them instead.

## Demo entry

`submissions/example-fzf.store.md` exists only to test the pipeline end-to-end
and will be deleted before public launch.
