#!/usr/bin/env bash
set -euo pipefail

# Initialize a bare repo plus sibling worktrees in the current directory.
# Based on https://dev.to/metal3d/git-worktree-like-a-boss-2j1b

usage() {
  printf 'usage: %s <repo-url>\n' "$(basename "$0")" >&2
}

if [[ $# -ne 1 || -z ${1:-} ]]; then
  usage
  exit 1
fi

repo_url=$1

if ! command -v git >/dev/null 2>&1; then
  printf 'error: git is not installed\n' >&2
  exit 1
fi

shopt -s nullglob dotglob
for entry in *; do
  # Allow the script itself to live in the container directory.
  if [[ $entry -ef $0 ]]; then
    continue
  fi
  printf 'error: current directory is not empty: %s\n' "$entry" >&2
  printf 'run this in a fresh directory\n' >&2
  exit 1
done

printf 'initializing bare worktree container...\n'
git clone --bare "$repo_url" .bare
printf 'gitdir: ./.bare\n' > .git
git config remote.origin.fetch '+refs/heads/*:refs/remotes/origin/*'
git fetch --all

printf 'setup complete\n'
printf 'next: git worktree add main\n'
