# Package quirks

Upstreams that do not follow a plain "latest GitHub release tag equals `pkgver`" pattern.
Read this before editing a listed package; if a case is not covered, report instead.

## Gauche family

- `gauche` — GitHub `shirok/Gauche`, but tags are `release0_9_15` (dots become
  underscores) and the asset is `Gauche-<ver>.tgz`. Do not compare the raw tag string to
  `pkgver`.
- `gauche-git` — VCS package, skipped by the `*-git` rule.
- `gauche-c-wrapper` — static tarball on koguro.net, no release API. Check the page.
- `gauche-dbd-pg` — GitHub `kahua/Gauche-dbd-pg`, tags `v<ver>`.
- `gauche-fastcgi` — GitHub `fbrosda/Gauche-fastcgi`, tags are plain `<ver>` without `v`.
- `gauche-json-c` — GitHub `fbrosda/gauche-json-c`, tags `v<ver>` with a release tarball.
- `gauche-kyotocabinet` — static tarball on karme.de, no release API.
- `gauche-makiki` — GitHub `shirok/Gauche-makiki`, tags `v<ver>`.

## Guile DBI family

`guile-dbi`, `guile-dbd-mysql`, `guile-dbd-postgresql`, and `guile-dbd-sqlite3` all build
from the single repo `opencog/guile-dbi`. Their sources are `<pkgdepend>-<ver>.tar.gz`
with `pkgdepend=guile-dbi`, so one upstream release covers all four: bump them together
and keep the shared version.

## Other upstreams

- `binfmtc` — netfort.gr.jp download page; version is in the tarball name
  (`binfmtc-<ver>.tar.gz`). No release API.
- `guile-gcrypt` — Codeberg releases, tags `v<ver>`.
- `guile-json` — Savannah download mirror; plain `<ver>.tar.gz` plus `.sig`. Verify the
  signature when possible.
- `guile-websocket` — `files.dthompson.us` releases; plain tarball, no API.
- `slib` — MIT ftpdir zip; versions look like `3c3`. No release API.
- `pi-hole-core`, `pi-hole-web` — GitHub `pi-hole/pi-hole` and `pi-hole/web`, tags
  `v<ver>`. The version tracks the Pi-hole release, not the repo's own semver.

## pi-hole-ftl-bin

The package ships prebuilt binaries per architecture. `PKGBUILD` maps `CARCH` to an
`_arch` suffix and defines a separate `sha256sums` entry for each of `i686`, `x86_64`,
`armv6h`, `armv7h`, and `aarch64`. When bumping:

- Update every architecture's checksum, not just the one you tested.
- Keep the extra `sha256sums` entries for `LICENSE`, the tmpfile, sysuser, and service.
- If an asset is missing for an architecture, report it instead of editing.
