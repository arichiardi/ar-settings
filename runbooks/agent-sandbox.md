# Runbook: agent-sandbox machine (systemd-nspawn)

**Scope.** Set up a systemd-nspawn machine that runs pi as an agent user,
impersonating the operator: own rootfs, own user, own gpg-agent, with the
operator's working state bound in from the host. Host-agnostic. Run on the
target box.

Every host-specific value is a `<placeholder>` resolved by the Preflight.
Nothing destructive; every phase has a rollback.

Runs in three kinds of shell:

- `[admin]` = the admin user with `sudo`.
- `[machine]` = a shell inside the machine (`machinectl shell <machine>`),
  as root unless a step says otherwise.
- `[either]` = read-only, safe in either shell.

---

## Conventions

- `[admin]` the admin user with `sudo`. Every privileged command lives here.
- `[machine]` a shell inside the machine, opened with `machinectl shell
  <machine>` (root). The operator opens it; the runbook only names which
  shell a step needs.
- `[either]` read-only, safe in both shells.
- Never write `sudo -u <user> <cmd>`. Open the shell as the user instead.
- `~` differs between shells. Write absolute paths for staged files.
- A block that mixes realms is two steps: run its `[admin]` lines in the
  admin shell, then switch to `[machine]` for the rest.
- A root-owned file in a system path (for example
  `/etc/systemd/nspawn/*.nspawn`) may omit `-o root -g root`; stated once
  here instead of repeating it on every line.

---

## Preflight — resolve host facts on the box

Run on the target box and fill every `<placeholder>`. Do not carry values
from a prior run.

| placeholder | resolve from |
|-------------|--------------|
| `<machine>` | default `agent-sandbox`; **ask the operator** to confirm |
| `<user>` | default `$USER-agent`; **ask the operator** to confirm |
| `<home>` | the operator's home inside the machine (default: the operator's own home path); **ask the operator** to confirm |
| `<ssh-key-files>` | SSH private key files to provision into the machine (may be none; keys may live only in the keyring); **ask the operator** |
| `<gpg-keyids>` | GPG secret keyids to export for the machine (SSH + signing); **ask the operator** |
| `<staging>` | staging dir for the key export; the operator picks it (default `tmp=$(mktemp -d)` on the host), bound read-only into the machine for key import |

MUST CONFIRM on-box before Phase 3:

- The operator confirms `<machine>`, `<user>`, and `<home>`.
- The operator confirms `<ssh-key-files>` and `<gpg-keyids>` (empty is fine).
- `machinectl pull-tar` can reach the Arch download host (Phase 0 `Expect`).

---

## Checklist

- [ ] Phase 0: pull the Arch bootstrap image
- [ ] Phase 1: machine settings file with binds
- [ ] Phase 2: export keys on the host (SSH + GPG)
- [ ] Phase 3: init script inside the machine (user, keys, agent)
- [ ] Phase 4: start and verify

---

## Phase 0: pull the Arch bootstrap image

```bash
# [admin]
machinectl pull-tar https://archlinux.org/download/archlinux-bootstrap-x86_64.tar.gz
```

Why: the machine needs a rootfs. The Arch bootstrap ships systemd, so
`--boot` works with no extra install, and it is the same distro as the host.

Expect: the image lands under `/var/lib/machines/<machine>/` and
`machinectl list` shows it.

Rollback: `sudo rm -rf /var/lib/machines/<machine>`.

---

## Phase 1: machine settings file with binds

```bash
# [admin]
sudo install -d -o root -g root -m 755 /etc/systemd/nspawn
sudo install -m 644 -o root -g root /dev/stdin /etc/systemd/nspawn/<machine>.nspawn <<'EOF'
[Exec]
Boot=yes
PrivateUsers=yes
Environment=HOME=<home>

[Files]
BindReadOnly=/etc/ca-certificates
BindReadOnly=/etc/ssl
BindReadOnly=/etc/systemd/system
BindReadOnly=/opt
BindReadOnly=/usr/share/ca-certificates
BindReadOnly=<home>/.tool-versions
BindReadOnly=<home>/.ssh/config
BindReadOnly=<home>/.ssh/authorized_keys
BindReadOnly=<home>/.ssh/*.pub
Bind=<home>/.agents
Bind=<home>/.babashka
Bind=<home>/.cache/clojure
Bind=<home>/.config/clojure
Bind=<home>/.config/emacs
Bind=<home>/.config/goose
Bind=<home>/.config/pi
Bind=<home>/.deps.clj
Bind=<home>/.gitlibs
Bind=<home>/.local/bin
Bind=<home>/.m2
Bind=<home>/.pi
Bind=<home>/git
Bind=<home>/tmp
Bind=<home>/.ssh/known_hosts
Bind=/opt/llm
Bind=/var/lib/llm
EOF
```

Why: the settings file persists the binds and boot mode, replacing the shell
profile plumbing. RW binds are the working state (git, pi config and
sessions, caches); RO binds are read-only references. `PrivateUsers=yes`
keeps container root unprivileged on the host.

Expect: `machinectl show <machine> -p SettingsFile` names the file.

Rollback: `sudo rm /etc/systemd/nspawn/<machine>.nspawn`.

---

## Phase 2: export keys on the host

Stage the exports in a temp dir, then import them in Phase 3.

```bash
# [admin] — interactive pinentry prompts; this is the security boundary
tmp="${STAGING:-$(mktemp -d)}"
echo "staging: $tmp"

# SSH key files (file-based keys only; skip if none)
for k in <ssh-key-files>; do
    install -m 600 "$HOME/.ssh/$k" "$tmp/$k"
done

# GPG secret keys (covers SSH via the agent and commit signing)
for id in <gpg-keyids>; do
    gpg --export-secret-keys "$id" | install -m 600 /dev/stdin "$tmp/$id.asc"
done
```

Why: the machine must use the operator's keys, but only the chosen ones.
Exporting on the host keeps the passphrase prompt in the operator's own
terminal; nothing is generated inside the machine.

Expect: `<staging>` holds one file per key, mode `600` (the `install` and
`mktemp` modes). Record the staging path for Phase 3.

Rollback: `rm -rf <staging>` (the exports are copies; the host keyring is
untouched).

---

## Phase 3: init script inside the machine

Bind the staging dir read-only, then run the init script once. It is
idempotent: re-running it is a no-op for existing state.

```bash
# [admin]
machinectl start <machine>
machinectl bind --read-only <machine> <staging> /staging
```

```bash
# [admin] install the init script from the nspawn-machine skill
sudo install -m 755 -o root -g root \
    <ar-llm>/skills/nspawn-machine/scripts/init-machine.sh \
    /var/lib/machines/<machine>/usr/local/sbin/init-machine.sh
```

```bash
# [machine] as root
/usr/local/sbin/init-machine.sh <user> <home> /staging
```

Why: the init script is versioned in the `nspawn-machine` skill, not
embedded in this runbook. It creates the user, installs only the
exported keys, and leaves a manually launched gpg-agent (the
`no-autostart` guard, matching `runbooks/gpg-user-agents.md`) instead
of a systemd-managed one.

Expect: `id <user>` succeeds; `ls -la <home>/.ssh` shows the keys at
`600`; `sudo -u <user> gpg --list-secret-keys` lists `<gpg-keyids>`.

Rollback: `userdel -r <user>`; `machinectl unbind-volume <machine> /staging`.

---

## Phase 4: start and verify

```bash
# [admin]
machinectl enable <machine>
machinectl start <machine>
machinectl shell <user>@<machine> 'id; echo HOME=$HOME; ssh-add -l'
```

Why: confirm the machine boots, the user exists, and the agent serves only
the provisioned keys.

Expect: the shell prints `uid=<user>`, `HOME=<home>`, and `ssh-add -l`
lists only the provisioned keys.

Rollback: `machinectl disable --now <machine>`.

---

## Stop signs

| symptom | cause | rollback |
|---------|-------|----------|
| `pull-tar` fails | download host unreachable | retry; nothing written yet |
| machine boots but `HOME` is wrong | `<home>` confirmed wrong in Preflight | fix the settings file, `machinectl reboot <machine>` |
| `ssh-add -l` lists extra keys | staging held more than `<ssh-key-files>`/`<gpg-keyids>` | re-run Phase 2 with the confirmed lists, re-import |
| init script leaves a half-provisioned user | script failed midway | `userdel -r <user>`, re-run Phase 3 |
| staging dir remains bound | Phase 3 did not finish | `machinectl unbind-volume <machine> /staging`; `rm -rf <staging>` |

## Deferred

- A systemd user service inside the machine for the gpg-agent (the manual
  launch is the current model, matching `runbooks/gpg-user-agents.md`).
- Network shaping (veth/bridge) if the machine should not share the host
  network.
- GPU passthrough (not needed for pi).
