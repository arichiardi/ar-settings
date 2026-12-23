# ar-settings: agent guide

Instructions for AI coding agents that work in this repository.

## What this repository is

`ar-settings` holds the author's machine settings, configs, and provisioning
scripts. The repository is the source of truth. Scripts copy files from the
repository into live system locations.

## Layout

The repository keeps three mirror roots. Each root maps to a live location.

| Repo path | Live target | Content |
| --- | --- | --- |
| `home/` | `$HOME` | dotfiles, `.config/`, `.local/bin/`, bash and profile fragments |
| `etc/` | `/etc` | system config such as `gitconfig`, `sudoers.d`, `caddy`, `conf.d` |
| `usr/` | `/usr/local` | helper binaries under `usr/local/bin/`, Emacs site-lisp, icons |

Other paths:

- `bootstrap/` - first-run scripts. They restore GPG keys and config, and clone
  the settings repository on a new machine.
- `initialize/bin/` - numbered scripts that populate `$HOME`.
- `init-*` - per-component installers at the repository root, for example
  `init-i3`, `init-sway`, `init-caddy`, `init-etc`.
- `install-dev-tools` - developer tooling installer.
- `secrets/` - KeePass databases (`.kdbx`). Never touch these files.
- `home/.config/llm/prompts/` - prompt templates.
- `home/.config/pi/` - pi coding agent configuration that mirrors `~/.config/pi`.

## Safety rules

These rules are critical. Violation changes the live machine or destroys data.

1. Never run a script that mutates the live system autonomously. That set is a
   judgment call that the user and the agent decide per case. It includes
   `bootstrap/bin/*`, `initialize/bin/*`, root `init-*` scripts, and
   `install-*` scripts. Ask the user before any such script runs.
2. Never decrypt, move, rename, or edit an encrypted file without explicit
   user approval for that file. Encrypted files include `secrets/*.kdbx`,
   `etc/*.gpg`, `etc/*.enc`, `etc/**/*.enc`, any `*.gpg`, `*.enc`, `*.kdbx`,
   or `*.age`, and files under `home/.gnupg`. Never ask `gpg-agent` for a
   cached passphrase. Never type a passphrase for the user.
3. Detect encrypted files before you act. List every `*.gpg`, `*.enc`,
   `*.kdbx`, and `*.age` file under the tree and ask the user. Ask before you
   read, grep, diff, or decrypt any of them. `rg` and `grep` read plaintext
   bytes. A match in an encrypted file is noise, not content.
4. Treat implicit decryption as decryption. Some tools decrypt without a clear
   command:
   - `git log -S`, `git log -p`, and `git diff` decrypt blobs when
     `.gitattributes` maps a path to the `gpg` diff driver.
   Ask the user before you run these commands.
5. Never run `secret`, `secrets-*`, `vault-*`, `pass`, `age`, `sops`, or
   `gpg` to print or export decrypted content. The `secrets-*` helpers wipe
   the source file after a successful copy.
6. Never write outside the repository working tree without explicit user
   approval. Editing a file in `home/` or `etc/` is a repository edit. Editing
   `$HOME` or `/etc` directly is a live-system edit.
7. Treat the `initialize` scripts as merge tools. They run `vimdiff` against
   live files. They are interactive and destructive.

## Private config and data

Never commit a private value in plaintext. Private values include a custom
domain, hostname, IP address, token, key, account identifier, and network
detail. A DNS name and an RFC1918 private IP count as private values. This
covers `baseUrl`, CORS origins, and allowed-host settings. When you see one,
stop and ask the user, and propose to encrypt the file.

`gpg-backup-to-repo` snapshots a live machine file into the repository as
`<repo_path>.gpg`. Prefer `.gpg` files. The entries live as
`gpg_managed_files` in `home/.local/bin/gpg-helpers.sh`, shared with
`gpg-restore-from-repo`. Add a `"<machine_path>:<repo_path>"` entry there
and run the script from the repository root. Pass a full live path to
update selected entries only, for example
`./gpg-backup-to-repo ~/.config/pi/agent/models.json`.
`gpg-restore-from-repo` runs the reverse: it diffs each decrypted file
against the live file, confirms per file, and only then writes it.
Use `--dry-run` to show diffs without writing.

Known private files:

- `home/.config/pi/agent/models.json` - encrypted as `models.json.gpg`. It
  holds local provider endpoints and tokens.

### Commit messages

Never put a private value in a commit message. A message is public once the
commit is pushed. Write no custom domain, hostname, FQDN, sub-domain, IP
address, token, key, account identifier, or network detail in a subject or
body. Describe the host by its role, for example "the AI host" or "the search
upstream". Use a port, a path, or a service name when the exact value is not
needed.

This rule applies to every place a message string is stored:

- `git commit`, `git commit --amend`, and any rebase message.
- A `rebase -i` label, for example `label <topic>` or `reset <ref>`.
- `git notes`, tag messages, and a merge message.
- A tool-authored message that you write, such as a scripted commit.

Write no account identifier. A home directory path is an account identifier, so
write `~/.config/git/ignore` and not `/home/<user>/.config/git/ignore`. The same
holds for `/Users/<user>` and `/mnt/<user>`. Describe the path by its role.

Scan your own message text before you commit. The `.githooks` hooks are the
backstop: `prepare-commit-msg` replaces a custom DNS name with
`[custom-domain]`, and `pre-commit` blocks a custom DNS name in staged files or
in the message. A block is a signal to rewrite the message, not a reason to use
`--no-verify`.

## Script conventions

- Use `#!/usr/bin/env bash`. Every script sets `set -euo pipefail`.
- Root `init-*` scripts run from the repository root. They source
  `./usr/local/bin/ar-helpers.sh`.
- `initialize/bin/*` scripts resolve `repo_root` from `git rev-parse` and must
  run from inside the repository.
- Use the helper functions for output and guards:
  - `echo_info`, `echo_warn`, `echo_fail`, `echo_ok` for messages.
  - `confirm "message"` before a system change. It is a no-op when stdin is not
    a terminal.
  - `pkg_detect` and `pkg_run` for package operations. They support pacman, yay,
    apk, apt-get.
- Keep scripts idempotent. A second run must not corrupt state.
- Keep the existing numbered `NN-name` ordering in `bootstrap/bin` and
  `initialize/bin`.

## Testing and verification

Verify changes as follows.

1. Check shell syntax for each changed script:
   ```shell
   bash -n path/to/script
   ```
2. Check whitespace and conflict markers:
   ```shell
   git diff --check
   ```
3. For config files, compare the repository file with the live file before you
   propose a change:
   ```shell
   git diff --no-index "$HOME/.config/foo" home/.config/foo
   ```
4. State which checks you ran. Do not claim a script works. Say that syntax
   passes and that runtime behavior needs the user's machine.
5. Scan the staged tree for private values before you commit:
   ```shell
   .githooks/pre-commit
   ```
   `pre-commit` blocks RFC1918 IPs, custom DNS names in staged files, and
   custom DNS names in the commit message. The deny list lives inside
   `.githooks/pre-commit` and `.githooks/prepare-commit-msg`. Do not create a
   plaintext domain list file; it leaks the value it guards. `prepare-commit-msg`
   does not rewrite an account identifier, so check that yourself. Install the
   hooks once per clone:
   ```shell
   git config core.hooksPath .githooks
   ```

### GPG in the agent sandbox

The passphrase prompt is wired up. Run the gpg call. On any gpg failure,
stop and report the exact error. Do not retry with a workaround.

Rules for gpg calls made by the agent:

- Never pass `--pinentry-mode=loopback`. The sandbox has no tty, so the
  call fails. Drop loopback from `gpg_symmetric_args`.
- Never write to `/dev/null`. The sandbox blocks it. Write decrypted output
  to a temp file, then remove it.
- Never print decrypted content. Redact tokens, keys, and private endpoints.

To re-encrypt a file, use `./gpg-backup-to-repo <live_path>` from the
repository root. It verifies the round-trip. The verify step uses loopback
and `/dev/null`, so it requires a real tty and will fail in-sandbox.

## Editing rules

- Edit files under `home/`, `etc/`, and `usr/` as repository files. Do not copy
  them into place. The user runs the init scripts.
- Preserve the mirror layout. A file in `home/.config/x` belongs to
  `$HOME/.config/x`.
- Do not reformat existing config files. Change only the lines that the task
  needs.
- Do not add a `README.md` section for a change unless the user asks.

## Error handling

- On failure, report the exact command and the exact error. Propose the minimal
  fix. Retry at most 3 times.
- If a task needs a live-system change, stop and ask. Do not work around a
  sandbox restriction.
- If a referenced tool is missing, fall back to a plain shell equivalent and say
  so.

## Success criteria

A change is complete when:

1. The repository edit matches the requested behavior.
2. `bash -n` passes for each changed script.
3. `git diff --check` reports no problems.
4. The user knows which steps still require a live machine.
