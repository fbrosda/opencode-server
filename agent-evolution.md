# Personal agent server — research and next steps

Research date: 2026-11-28. OpenCode V2 docs at <https://opencode.ai/docs/> are the source of truth; the daemon on this host is v2.4.2.

## Direction

**Event-driven, not calendar-driven.** The server does not generate enough activity to justify daily reports. Use the existing watch as the trigger, act only when something changes, and notify only when a result needs attention.

## What exists today

- Dedicated, unprivileged `opencode serve` daemon on `127.0.0.1:4096`, published privately through Tailscale Serve or an SSH tunnel. Web UI, TUI, HTTP API, and Code Mode tools are available.
- Automation **“AUR upstream drift check”** (`aut_22e2739aa001MhLNk4weKf8oRP`): cron `0 16 * * *` (Europe/Berlin), report-only. It delivers its prompt into a dedicated `build`-agent session (`ses_dd1d8e384ffet8pMKrm9uiIbS8`, "AUR drift check inbox") with model `opencode/big-pickle`, loads the repo-tracked `skills/aur-drift/` workflow, checks PKGBUILDs under `/home/opencode/aur`, drafts version bumps as unstaged edits, writes `/home/opencode/aur/REPORT.md`, and explicitly does not commit or push. This is the current proactive layer. A session target is required: on the anonymous free tier, automation runs that spawn a `general` subagent are refused instantly with `provider.free-limit` (2026-11-28 to 2026-11-30), while the same prompt delivered into a session runs normally.
- `opencode-server/` is the version-controlled home for setup docs, scripts, and config snippets; `git-wtc.sh` provides worktree containers for project clones.
- Root-owned guardrails currently deny `sudo`, `pkexec`, `eval`, MCP servers, plugins, and `.ssh` reads; `rm` and `git push` require confirmation.

## Approaches surveyed

| Approach | What it provides | Fit |
| --- | --- | --- |
| Reactive always-on server | Interactive coding via web/TUI/API | Already in place |
| Built-in automations (`at`, `every`, `cron`, MCP events) | Proactive runs without a new process | Available now; primary mechanism |
| Cron / systemd + `opencode run` | Stateless one-shot jobs, JSON output | Useful for batch work when needed |
| Chat gateways (OpenClaw, Pipa) | Phone chat, channels, delivery, file memory | Deferred; a second control plane |
| SDK/API conductor | Durable queue, one session + worktree per task | Deferred until volume justifies it |
| Sandboxed one-shot fleet | Container isolation, credential separation | Later hardening step |

On memory: prefer reviewed, versioned Markdown (`AGENTS.md`, `instructions`, `references`, `skills`) over a stateful memory service. A later invocation must not blindly trust instructions written by an earlier one.

## Options considered

| Option | Shape | Verdict |
| --- | --- | --- |
| Web UI only | Automations write git-tracked reports; read them in the existing UI | Viable baseline |
| Thin chat bridge | Small Telegram service with inbox/outbox and push | Unnecessary; mail is sufficient |
| SDK conductor | Queue, worktree per task, structured status | Only if work accumulates |
| OpenClaw gateway | Chat-first personal assistant with OpenCode as coding backend | Not needed at present |

## Need-driven pathway

1. **Now — foundation only.** Keep reusable workflows in `opencode-server/`: skills, commands, and narrowly permissioned subagents. The AUR workflow is the first one (`skills/aur-drift/`). Do not add periodic digests.
2. **When integrations are needed — enable MCP/plugins narrowly.** Relax the root-owned policy for specific servers and plugins only; keep blanket denies as the default. OpenCode v2.4 supports MCP push events as automation triggers, so a watch can wake the agent only on a real change. This policy edit requires the user's privileges; the agent prepares the snippet and does not apply it.
3. **When the AUR watch finds drift — notify by mail.** Extend the existing automation (or a follow-up event automation) to send mail only when the result needs attention. Keep the transport credential in a root-only env file; the agent must not see it. A shell action is approved once at creation and records each run's output.
4. **When work actually piles up — isolate and orchestrate.** Use a git worktree per task. Add a small SDK conductor only if parallel work, retries, and approval gates become real requirements.

## Explicitly deferred

Daily/weekly reports, a Telegram bridge, OpenClaw, a vector/stateful memory service, root access, and container fleets.

## Necessary next steps / open items

- User decision on which MCP servers and plugins to allow; then a narrowly scoped policy edit by the user.
- User choice of mail transport (`msmtp` or local `mail`) and a root-only credential file outside the agent's reach.
- If the AUR automation should send mail, decide whether to extend its prompt with an approved shell action or add a separate event-driven automation.
- Keep this document and the global instructions in sync with any change of direction.

## References

- <https://opencode.ai/docs/>
- <https://opencode.ai/changelog/v2.4.0> — automations, MCP events, Code Mode
- <https://opencode.ai/docs/skills/>
- <https://opencode.ai/docs/commands/>
- <https://opencode.ai/docs/agents/>
- <https://opencode.ai/docs/instructions/>
- <https://opencode.ai/docs/policies/>
- <https://opencode.ai/docs/build/sdk/>
