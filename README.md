# opencode-server

OpenCode runs as a dedicated, unprivileged daemon on this Arch Linux machine. It is
reachable privately from a phone or laptop through Tailscale, or from another computer
through an SSH tunnel. The daemon has **no sudo rights**.

## Contents

- `opencode-remote.sh` — laptop-side helper. Opens an SSH tunnel to this machine and
  attaches the local `opencode` CLI to the remote daemon. It is kept as-is; see
  [Client script](#client-script).
- `git-wtc.sh` — initializes a bare repo with sibling worktrees in an empty directory;
  see [Worktree container](#worktree-container).
- `global-AGENTS.md` — mirror of the daemon's global instructions.
- `skills/` — repo-tracked agent skills, registered in the daemon config.
- `opencode.json.example` — guardrail config for §4.
- `opencode.jsonc.example` — daemon user config for §5.
- `opencode.service` — systemd unit for §8.
- This README — server setup commands, verification, pairing, and maintenance. The config
  files above are the source of truth; see [Config files](#config-files).
- `agent-evolution.md` — research notes and the need-driven roadmap for evolving the daemon.

## Architecture

```text
phone / laptop
   |  Tailscale HTTPS  https://<machine>.<tailnet>.ts.net
   |  or SSH tunnel    127.0.0.1:4096 -> arch:127.0.0.1:4096
   v
systemd: opencode.service
   User=opencode, WorkingDirectory=/home/opencode
   ExecStart=/usr/bin/opencode serve --hostname 127.0.0.1 --port 4096
   EnvironmentFile=/etc/opencode/opencode.env  (OPENCODE_PASSWORD)
```

Tailscale Serve proxies the loopback port to HTTPS on the tailnet. OpenCode itself
never binds to `0.0.0.0`.

---

## Server setup

Run the following on the Arch server as your normal `arch` user.

### 1. Preflight

```bash
opencode --version
cat /etc/os-release | head -n 3

if id opencode >/dev/null 2>&1; then
  echo "STOP: user 'opencode' already exists - investigate before continuing"
else
  echo "OK: user 'opencode' does not exist"
fi
```

### 2. Dedicated user and directories

Create every XDG directory explicitly. `install -d` on a deep path can leave leading
components owned by root, which causes `EACCES: permission denied, mkdir
'/home/opencode/.local/state'`.

The home and the XDG parent directories stay world-traversable (`0755`) because the
`arch` user reaches `/home/opencode/aur` through `/home/opencode`. Only the directories
that hold OpenCode state are restricted to `0750`.

```bash
sudo useradd --system --create-home --home-dir /home/opencode --shell /bin/bash opencode
sudo chmod 0755 /home/opencode

sudo install -d -m 0755 -o opencode -g opencode /home/opencode/.local
sudo install -d -m 0755 -o opencode -g opencode /home/opencode/.local/state
sudo install -d -m 0755 -o opencode -g opencode /home/opencode/.local/share
sudo install -d -m 0750 -o opencode -g opencode /home/opencode/.local/share/opencode
sudo install -d -m 0755 -o opencode -g opencode /home/opencode/.cache
sudo install -d -m 0755 -o opencode -g opencode /home/opencode/.config
sudo install -d -m 0750 -o opencode -g opencode /home/opencode/.config/opencode

id opencode
```

If you ever tighten `/home/opencode` to `0750`, grant `arch` traverse access first so
AUR work keeps working:

```bash
sudo setfacl -m u:arch:x /home/opencode
```

### 3. Web UI password and environment file

```bash
PW=$(openssl rand -base64 32 | tr -d '\n')

sudo install -d -m 0750 -o root -g root /etc/opencode

{
  printf 'OPENCODE_PASSWORD="%s"\n' "$PW"
  printf 'OPENCODE_LOG_LEVEL=info\n'
} | sudo tee /etc/opencode/opencode.env >/dev/null

sudo chmod 0600 /etc/opencode/opencode.env
sudo chown root:root /etc/opencode/opencode.env

printf 'SAVE THIS PASSWORD: %s\n' "$PW"
```

Changing `OPENCODE_PASSWORD` signs out every web session.

### 4. Guardrails

The rules live in a **root-owned machine-wide config** at `/etc/opencode/opencode.json`.
This is deliberate: the daemon cannot edit it, and the same policy applies to every
OpenCode instance on this host. The trade-off is that sessions run as `arch` also lose
`sudo`, MCP servers, and plugins.

```bash
sudo install -o root -g root -m 0644 \
  /home/opencode/opencode-server/opencode.json.example /etc/opencode/opencode.json
```

If you ever need the `arch` user's own sessions to keep `sudo` and plugins, install the
same file at `/home/opencode/opencode.json` instead. Config discovery loads it because
the daemon's working directory is `/home/opencode`, and the rules then apply only to the
daemon. Do not keep both copies.

### 5. Daemon user config

```bash
sudo install -o opencode -g opencode -m 0644 \
  /home/opencode/opencode-server/opencode.jsonc.example \
  /home/opencode/.config/opencode/opencode.jsonc
```

Config edits reload live; no restart is needed for config files.

### 6. Provider credentials

Credentials are per-user, so authenticate as `opencode`, not `arch`.

Console OAuth:

```bash
sudo -iu opencode opencode auth login
sudo -iu opencode opencode auth list
```

Or, for an API key, append it to the root-only env file:

```bash
read -rsp 'API key: ' KEY && echo
printf 'ANTHROPIC_API_KEY="%s"\n' "$KEY" | sudo tee -a /etc/opencode/opencode.env >/dev/null
unset KEY
sudo chmod 0600 /etc/opencode/opencode.env
```

### 7. Tailscale

```bash
sudo pacman -S --needed tailscale
sudo systemctl enable --now tailscaled
sudo tailscale up
```

Install Tailscale on the phone and log into the same tailnet. If MagicDNS names do not
resolve:

```bash
tailscale set --accept-dns=true
```

### 8. systemd service

```bash
sudo install -o root -g root -m 0644 \
  /home/opencode/opencode-server/opencode.service /etc/systemd/system/opencode.service

sudo systemctl daemon-reload
sudo systemctl enable --now opencode.service
sudo systemctl status opencode.service --no-pager
```

Do not use `opencode service set ...` here: that configures the shared background
service, not `opencode serve`. Do not add `NoNewPrivileges=yes`.

### 9. Publish through Tailscale Serve

```bash
tailscale serve --bg 4096
tailscale serve status

NAME=$(tailscale status --json | python3 -c 'import json,sys; print(json.load(sys.stdin)["Self"]["DNSName"].rstrip("."))')
printf 'Open this on your phone: https://%s\n' "$NAME"
```

No firewall changes are needed because OpenCode listens only on loopback.

### 10. Verify

```bash
PW=$(sudo sed -n 's/^OPENCODE_PASSWORD="\(.*\)"$/\1/p' /etc/opencode/opencode.env)
curl -fsS -u "opencode:$PW" http://127.0.0.1:4096/api/info | head -c 500
echo
unset PW

sudo -iu opencode sudo -n true && echo "UNEXPECTED: sudo works" || echo "OK: sudo denied"
sudo -iu opencode opencode debug paths
sudo journalctl -u opencode.service -n 50 --no-pager
```

### 11. Sign in from the phone with a QR code

The web UI is password-protected, but a one-time pairing link avoids typing the
password on a phone. Install `qrencode` once:

```bash
sudo pacman -S --needed qrencode
```

Generate a single-use link and render it as a QR code in the terminal:

```bash
PW=$(sudo sed -n 's/^OPENCODE_PASSWORD="\(.*\)"$/\1/p' /etc/opencode/opencode.env)
NAME=$(tailscale status --json | python3 -c 'import json,sys; print(json.load(sys.stdin)["Self"]["DNSName"].rstrip("."))')
CODE=$(curl -fsS -X POST -u "opencode:$PW" http://127.0.0.1:4096/api/pair | python3 -c 'import json,sys; print(json.load(sys.stdin)["code"])')
URL="https://$NAME/auth/connect/$CODE"

printf 'Scan this within 5 minutes:\n%s\n\n' "$URL"
qrencode -t ANSIUTF8 "$URL"

unset PW CODE URL NAME
```

The link is single-use and expires in about 5 minutes. The resulting cookie lasts 30
days; generating a new QR or changing the password invalidates old sessions.

---

## Client script

`opencode-remote.sh` is intended for your **local** machine:

```bash
scp arch@<server>:opencode-server/opencode-remote.sh ~/.local/bin/opencode-remote
chmod +x ~/.local/bin/opencode-remote
```

Requirements on the local machine: `bash`, `ssh`, `pass`, and `opencode`.

Current hard-coded values in the script:

- SSH host: `arch`
- pass entry: `/machines/arch/opencode`
- local port: `4096` (override with `LOCAL_PORT`)
- remote port: `4096` (override with `REMOTE_PORT`)

Usage:

```bash
opencode-remote                 # attach with default ports
opencode-remote --continue      # extra arguments go to opencode
LOCAL_PORT=5096 opencode-remote # if local 4096 is busy
```

The script reads the password from `pass`, opens
`ssh -N -T -L 4096:127.0.0.1:4096 arch`, and runs
`opencode --server http://127.0.0.1:4096`. On exit it kills the tunnel.

Note: this version does not wait for the tunnel to become ready. If the SSH connection
takes unusually long, `opencode --server` may fail on the first attempt; simply rerun
it.

---

## Worktree container

`git-wtc.sh` follows [Git worktree like a boss](https://dev.to/metal3d/git-worktree-like-a-boss-2j1b):
one hidden `.bare` repository, a `.git` pointer at the container root, and each checked-out
branch in a sibling directory.

Run it in a fresh directory:

```bash
mkdir myproject
cd myproject
/path/to/git-wtc.sh git@github.com:user/repo.git
git worktree add main
```

The script refuses to run in a non-empty directory (except for itself), clones into `.bare`,
points `.git` at it, configures remote-tracking for all branches, and fetches. Add more
worktrees with `git worktree add <dir> [-b <branch>] [<start-point>]`; branch names with
slashes create nested directories.

---

## Config files

Edit these files in the repo first, then install the templates with the commands in §4,
§5, and §8. `global-AGENTS.md` is synced manually to the live instructions path. OpenCode
config edits reload live; a changed systemd unit needs `systemctl daemon-reload` and a
restart only when the unit itself changes.

- `global-AGENTS.md` → `/home/opencode/.config/opencode/AGENTS.md` (daemon instructions).
  This repo's `AGENTS.md` stays as-is — it holds repo-specific notes.
- `opencode.json.example` → `/etc/opencode/opencode.json` (§4 root-owned, machine-wide
  guardrails). The active file is root-owned, so treat this as a template to verify, not a
  confirmed copy. Do not point the service at the repo file.
- `opencode.jsonc.example` → `/home/opencode/.config/opencode/opencode.jsonc` (§5 daemon
  user config).
- `skills/` → registered in the daemon config by absolute path
  (`"skills": ["/home/opencode/opencode-server/skills"]`). No copy or sync step.
- `opencode.service` → `/etc/systemd/system/opencode.service` (§8 systemd unit).

The env file `/etc/opencode/opencode.env` stays out of the repo: it holds the web password
and optional API keys.

Commits made by the daemon are authored as `OpenCode Agent <agent@opencode.local>`. That
identity is intentional, so agent commits are distinguishable from the user's own.

---

## Maintenance

### Backup

```bash
sudo tar -C / -czf "/root/opencode-backup-$(date +%F).tar.gz" \
  home/opencode etc/opencode etc/systemd/system/opencode.service
```

### Rotate the web password

```bash
PW=$(openssl rand -base64 32 | tr -d '\n')
sudo sed -i "s|^OPENCODE_PASSWORD=.*|OPENCODE_PASSWORD=\"$PW\"|" /etc/opencode/opencode.env
sudo systemctl restart opencode.service
printf 'NEW PASSWORD - save it: %s\n' "$PW"
unset PW
```

### After upgrading the OpenCode binary

```bash
sudo systemctl restart opencode.service
```

### Health

```bash
sudo systemctl status opencode.service --no-pager
sudo journalctl -u opencode.service -f
tailscale serve status
```

### Rollback

```bash
sudo systemctl disable --now opencode.service
sudo rm -f /etc/systemd/system/opencode.service
tailscale serve reset
sudo systemctl disable --now tailscaled
sudo userdel -r opencode
sudo rm -rf /etc/opencode
sudo systemctl daemon-reload
```

`userdel -r` deletes `/home/opencode`, including sessions and credentials. Restore from
the backup first if needed. No sudoers file was ever created, so there is nothing to
remove there.

## Security notes

- The agent user is unprivileged. There is no `/etc/sudoers.d/opencode`.
- Root-owned guardrails cannot be edited by the agent user.
- Access is private: Tailscale with HTTPS, or an SSH tunnel. The port is never exposed
  on the LAN.
- If you later want to delegate upgrades, the smallest safe addition is exactly
  `opencode ALL=(root) NOPASSWD: /usr/bin/pacman -Syu` plus an `ask` rule for `sudo *`.
  Do not grant a wildcard `pacman -S *`: pacman flags such as `--config`, `--hookdir`
  and `--root` can turn that into arbitrary root code execution.
