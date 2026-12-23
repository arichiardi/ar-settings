#!/usr/bin/env bash

gpg_s2k_args="--s2k-mode 3 --s2k-digest-algo SHA256 --s2k-cipher-algo AES256 --s2k-count 65011712"

gpg_symmetric_args="--cipher-algo aes256 \
  --digest-algo sha256 \
  --cert-digest-algo sha256 \
  --compress-algo none -z 0 \
  --force-mdc \
  --no-greeting \
  --pinentry-mode=loopback \
  $gpg_s2k_args"

# Files managed as GPG symmetric ciphertext in the repository.
# Each entry is "live_path:repo_path". The repository holds
# <repo_path>.gpg. gpg-backup-to-repo encrypts live to repo.
# gpg-restore-from-repo decrypts repo to live.
gpg_managed_files=(
    "/etc/caddy/Caddyfile:etc/caddy/Caddyfile"
    "/etc/caddy/conf.d/alba.conf:etc/caddy/conf.d/alba.conf"
    "/etc/caddy/conf.d/alba/ai-api-handler.caddy:etc/caddy/conf.d/alba/ai-api-handler.caddy"
    "/etc/caddy/conf.d/alba/llamaswap_handler.caddy:etc/caddy/conf.d/alba/llamaswap_handler.caddy"
    "$HOME/.config/pi/agent/models.json:home/.config/pi/agent/models.json"
    "$HOME/.config/pi/agent/settings.json:home/.config/pi/agent/settings.json"
    "$HOME/.config/pi/agent/ar-llm/handoff.json:home/.config/pi/agent/ar-llm/handoff.json"
    "$HOME/.config/pi/agent/ar-llm/custom-compaction.json:home/.config/pi/agent/ar-llm/custom-compaction.json"
    "$HOME/.config/pi/agent/ar-llm/dir-providers.json:home/.config/pi/agent/ar-llm/dir-providers.json"
    "$HOME/.config/pi/agent/ar-llm/skill-request-params.json:home/.config/pi/agent/ar-llm/skill-request-params.json"
)
