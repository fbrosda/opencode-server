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
  not in loose files elsewhere. Commit and push changes to this repo; `git push`
  requires confirmation under the guardrail (see `opencode-server/AGENTS.md`).
- Live config under `/home/opencode/.config/opencode/` may still be edited in place so
  changes take effect, but keep the authoritative copy in the repo.
- Research notes and the need-driven roadmap live in
  `opencode-server/agent-evolution.md`.

## Operating mode: event-driven, not calendar-driven

- Do not create periodic or daily digests unless explicitly asked. The existing
  **AUR upstream drift check** automation is the proactive layer; extend it rather
  than adding a parallel scheduler.
- MCP servers and plugins are acceptable in principle, but enabling them requires a
  narrowly scoped policy edit by the user. Never work around the current denies.
- Notify by mail only for results that need attention; do not add a chat bridge or a
  personal-agent gateway unless requested. Keep notification credentials out of the
  agent's reach (root-only env file).
- Isolate concurrent work in git worktrees; add orchestration only when task volume
  justifies it.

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
