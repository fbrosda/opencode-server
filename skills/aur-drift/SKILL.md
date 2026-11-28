---
name: AUR drift check
description: Check the AUR PKGBUILDs under /home/opencode/aur for upstream version drift, draft updates in the working tree, and write a report. Report-only; never commits, pushes, or builds.
---

# AUR drift check

Check every package in `/home/opencode/aur` for upstream version drift and draft updates
as unstaged working-tree edits. This skill is report-only: never `git add`, `git commit`,
`git push`, delete files, or run builds.

## Scope

- One package per subdirectory: `/home/opencode/aur/<pkg>/PKGBUILD`.
- Enumerate the directories; do not rely on a hardcoded package list.
- Skip VCS packages whose `pkgver()` tracks upstream at build time: directories matching
  `*-git`.
- Read `references/quirks.md` before touching a package listed there.

## Workflow

1. Enumerate `*/PKGBUILD` under `/home/opencode/aur`, skipping `*-git`.
2. For each package, read `PKGBUILD` and `.SRCINFO` if present. Record `pkgver`,
   `pkgrel`, the upstream URL, and whether the version scheme is special.
3. Find the latest upstream release from the project's own source:
   - GitHub: `gh release view -R <owner>/<repo> --json tagName,url,publishedAt`, or
     `gh api repos/<owner>/<repo>/tags --jq '.[0].name'`.
   - Codeberg: `https://codeberg.org/api/v1/repos/<owner>/<repo>/releases/latest`.
   - Savannah or a plain download page: list the directory and compare version strings.
   Do not trust a search-engine result; verify at the authoritative source.
4. Compare with `pkgver`. Ignore `pkgrel`-only differences. If a tag cannot be mapped to a
   version reliably, mark the package `manual` and say why.
5. On drift, draft the update:
   - Bump `pkgver` and reset `pkgrel=1` when appropriate.
   - Run `updpkgsums` when checksums changed.
   - Regenerate metadata with `makepkg --printsrcinfo > .SRCINFO`.
   - Follow `references/quirks.md` for special layouts. If a package is not covered there,
     report instead of editing.
6. Do not build. Static checks only; never execute code from the sources.
7. Summarize in a table: package, current, latest, status
   (`up-to-date` / `drifted` / `drafted` / `manual`), action taken. List the files changed.
8. Write the same summary to `/home/opencode/aur/REPORT.md`, replacing the previous
   report, with a UTC timestamp at the top.

End by stating that edits are unstaged drafts and that nothing was committed or pushed.
