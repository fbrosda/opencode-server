# AGENTS.md

## Scope

Docs plus one client helper for an OpenCode daemon on Arch. No build, test, lint, or CI. `main` tracks an `upstream` remote. Work here normally means editing documentation, config snippets, or `opencode-remote.sh`.

## Do not change casually

- `opencode-remote.sh` is user-adjusted and intentionally minimal: hard-coded SSH host `arch`, pass entry `/machines/arch/opencode`, ports `4096`, no host argument, and no tunnel-ready wait loop. Do not refactor or "fix" it without an explicit request.
- It runs on the **local laptop**, not this server. It needs local `pass`, `ssh`, `opencode`, an `arch` SSH alias, and bash (`/dev/tcp` is bash-only).
- The daemon is unprivileged by design. Do not add sudoers or root access. The README's guardrail config denies `sudo`, `pkexec`, `eval`, plugins, MCP servers, and `.ssh` reads. Relaxing the MCP/plugin denies is a policy decision for the user, not the agent.

## Verified environment state

- `/etc/systemd/system/opencode.service` runs `opencode serve --hostname 127.0.0.1 --port 4096` as `opencode` with `EnvironmentFile=/etc/opencode/opencode.env`. `opencode service set ...` does not configure this process.
- `/etc/opencode/opencode.json` still exists, so machine-wide guardrails are active. This also blocks `sudo` from this repo's shell tool. README §4 recommends moving the rules to a root-owned `/home/opencode/opencode.json`; that move is not verified, and the `/etc` copy is still present.
- `/home/opencode` is mode `0750`, owned by `opencode`, so the daemon user can read and edit its own files. Privileged checks still need the user.
- Password/env changes require `systemctl restart opencode.service`; config-file edits reload live.

## Hard-won gotchas

- `install -d` on a deep path left `/home/opencode/.local` root-owned and the service failed with `EACCES ... mkdir '/home/opencode/.local/state'`. Create and chown each XDG directory explicitly (README §2).
- `opencode pair` rejects `--server`. For QR sign-in use `POST /api/pair` and `https://<tailnet-name>/auth/connect/<code>` (single-use, about 5 minutes; cookie lasts 30 days).
- OpenCode binds only to loopback; `tailscale serve --bg 4096` publishes it. Do not bind `0.0.0.0`.

## Verification

No test suite exists. Locally: `bash -n opencode-remote.sh`. For the daemon, use the manual `curl`, `systemctl`, `journalctl`, and `tailscale` checks in README §§10–11.

## Git

`main` tracks `upstream` at `https://github.com/fbrosda/opencode-server.git`; local identity is `Fabian Brosda <f.brosda@opencode>`. Documentation and config changes here are committed and pushed. `git push` requires confirmation under the guardrail.

Research notes and the need-driven roadmap are in `agent-evolution.md`. Keep `global-AGENTS.md` in sync with the live `/home/opencode/.config/opencode/AGENTS.md`.
