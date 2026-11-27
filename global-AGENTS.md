# Global OpenCode instructions

## This machine

- Arch Linux host running a dedicated, **unprivileged** OpenCode daemon as user `opencode`
  with working directory `/home/opencode`. It has no sudo rights. Never try to escalate,
  add sudoers entries, or work around the guardrails.
- The daemon listens only on `127.0.0.1:4096` via `opencode.service` (systemd). It is
  published privately through Tailscale Serve; a laptop can attach via an SSH tunnel.
  Do not bind to `0.0.0.0` or expose the port on the LAN.
- Authoritative setup, verification, and maintenance reference:
  `/home/opencode/opencode-server/README.md`. Read the relevant section before changing
  anything about the service.
- Key paths: service unit `/etc/systemd/system/opencode.service`, root-only env file
  `/etc/opencode/opencode.env`, root-owned guardrail config (README §4), daemon config
  `/home/opencode/.config/opencode/opencode.jsonc`. Provider credentials belong to the
  `opencode` user. Do not read, print, or edit secret material or root-owned config.
- Config-file edits reload live. Changing the password/env requires
  `systemctl restart opencode.service`, which needs privileges — ask the user to do it.
- Privileged commands (`sudo`, `systemctl` writes, `tailscale` changes) are unavailable
  to this session. Ask the user to run or confirm them rather than assuming state.

## Setup changes go in the `opencode-server` repo

- `/home/opencode/opencode-server/` is the version-controlled home for setup work:
  scripts, documentation, config snippets, and any additional skills belong there,
  not in loose files elsewhere. Ask the user before committing (see
  `opencode-server/AGENTS.md` for the repo's git notes).
- Live config under `/home/opencode/.config/opencode/` may still be edited in place so
  changes take effect, but keep the authoritative copy in the repo.

## Git clones: use `git-wtc.sh`

For **every git clone**, use the worktree-container script instead of plain `git clone`:

```bash
mkdir <project>
cd <project>
/home/opencode/opencode-server/git-wtc.sh <repo-url>
git worktree add main
```

It clones into a hidden `.bare` repo, writes a `.git` pointer at the container root,
configures remote-tracking for all branches, and fetches. Each checked-out branch lives
in a sibling worktree directory. The script refuses to run in a non-empty directory
(other than itself). Add more worktrees with
`git worktree add <dir> [-b <branch>] [<start-point>]`; branch names with slashes create
nested directories.

## Files not to change casually

- `opencode-server/opencode-remote.sh` is a user-adjusted **laptop-side** helper
  (hard-coded SSH host `arch`, pass entry `/machines/arch/opencode`, ports `4096`, no
  tunnel-ready wait). Do not refactor or "fix" it without an explicit request.
- `opencode-server/AGENTS.md` holds repo-specific notes for the setup files.

## Safety and verification

- Guardrails deny `sudo`, `pkexec`, `eval`, MCP servers, plugins, and `.ssh` reads;
  `rm` and `git push` require confirmation. Respect them.
- There is no test suite. Check shell scripts with `bash -n`; daemon health is verified
  manually with the `curl`, `systemctl`, `journalctl`, and `tailscale` commands in
  README §§10–11.
