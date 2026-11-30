# AGENTS.md

## Scope

Docs plus one client helper for an OpenCode daemon on Arch. No build, test, lint, or CI. `main` tracks an `upstream` remote. Work here normally means editing documentation, config snippets, or `opencode-remote.sh`.

## Do not change casually

- `opencode-remote.sh` is user-adjusted and intentionally minimal: hard-coded SSH host `arch`, pass entry `/machines/arch/opencode`, ports `4096`, no host argument, and no tunnel-ready wait loop. Do not refactor or "fix" it without an explicit request.
- It runs on the **local laptop**, not this server. It needs local `pass`, `ssh`, `opencode`, an `arch` SSH alias, and bash (`/dev/tcp` is bash-only).
- The daemon is unprivileged by design. Do not add sudoers or root access. The README's guardrail config denies `sudo`, `pkexec`, `eval`, plugins, MCP servers, and `.ssh` reads. Relaxing the MCP/plugin denies is a policy decision for the user, not the agent.

## Verified environment state

- `/etc/systemd/system/opencode.service` runs `opencode serve --hostname 127.0.0.1 --port 4096` as `opencode` with `EnvironmentFile=/etc/opencode/opencode.env`. `opencode service set ...` does not configure this process.
- `/etc/opencode/opencode.json` is the intended guardrail location and is machine-wide:
  it also denies `sudo`, MCP servers, and plugins for the `arch` user's OpenCode sessions.
  README §4 documents the trade-off; do not move it without a request.
- `/home/opencode` is mode `0755`, owned by `opencode`; `~/.config/opencode` and
  `~/.local/share/opencode` are `0750`. The home stays traversable because `arch` reaches
  `/home/opencode/aur` through it.
- Password/env changes require `systemctl restart opencode.service`; config-file edits reload live.

## Skills

Repo-tracked skills live in `skills/` and are registered in the daemon config by absolute
path (`"skills": ["/home/opencode/opencode-server/skills"]`). Add new skills there; there
is no install or copy step. `skills/aur-drift/` checks AUR packages for upstream drift.

## Hard-won gotchas

- `install -d` on a deep path left `/home/opencode/.local` root-owned and the service failed with `EACCES ... mkdir '/home/opencode/.local/state'`. Create and chown each XDG directory explicitly (README §2).
- `opencode pair` rejects `--server`. For QR sign-in use `POST /api/pair` and `https://<tailnet-name>/auth/connect/<code>` (single-use, about 5 minutes; cookie lasts 30 days).
- OpenCode binds only to loopback; `tailscale serve --bg 4096` publishes it. Do not bind `0.0.0.0`.
- Automations that spawn a subagent (`to: {subagent: "general"}`) are refused immediately on the
  anonymous free tier: `provider.free-limit`, zero tokens, ~0.4 s, `retryAfter` pointing at
  00:00 UTC. Delivering the same prompt into a session (`to: {session: …}`) works. The automation
  row still records `fired`, so a failed run leaves its only trace in the target session.
- Git trees owned by `arch` need an ownership exception for the daemon user, or every git call
  fails with *detected dubious ownership*:
  `git config --global --add safe.directory '/home/opencode/aur/*'` (set 2026-11-30).

## Verification

No test suite exists. Locally: `bash -n opencode-remote.sh`. For the daemon, use the manual `curl`, `systemctl`, `journalctl`, and `tailscale` checks in README §§10–11.

## Git

`main` tracks `upstream` at `https://github.com/fbrosda/opencode-server.git`. Commits are authored as `OpenCode Agent <agent@opencode.local>`, intentionally distinct from the user's own identity. Documentation and config changes here are committed and pushed. `git push` requires confirmation under the guardrail.

Research notes and the need-driven roadmap are in `agent-evolution.md`. Keep `global-AGENTS.md` in sync with the live `/home/opencode/.config/opencode/AGENTS.md`.
