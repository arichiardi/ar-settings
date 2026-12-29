# Skipping KDE theming
export QT_QPA_PLATFORMTHEME=
export QT_STYLE_OVERRIDE=fusion
export QT_QPA_PLATFORMTHEME_KDE=off

_sandbox_agent_primary_group=llm

_sandbox_agent_env_whitelist+=(
    GH_TOKEN
    LOCAL_ALBA_TOKEN
    ORG_ROAM_PI_MEMORY_TMPDIR
)

_sandbox_agent_dir_ro_whitelist+=(
    "/etc/ca-certificates"
    "/etc/ssl"
    "/etc/systemd/system"
    "/opt"
    "/usr/share/ca-certificates"
    "/var/lib/llm"
)

_sandbox_agent_dir_rw_whitelist+=(
    "/opt/llm"
)

export SANDBOX_AGENT_DIR_RO_WHITELIST="${_sandbox_agent_dir_ro_whitelist[*]}"
export SANDBOX_AGENT_DIR_RW_WHITELIST="${_sandbox_agent_dir_rw_whitelist[*]}"
export SANDBOX_AGENT_DIR_TMPFS_BINDS="${_sandbox_agent_dir_tmpfs_binds[*]}"
export SANDBOX_AGENT_ENV_WHITELIST="${_sandbox_agent_env_whitelist[*]}"
export SANDBOX_AGENT_PRIMARY_GROUP="${_sandbox_agent_primary_group:-}"
export SANDBOX_AGENT_SOCKET_WHITELIST="${_sandbox_agent_socket_whitelist[*]}"

# Preserved from the sandbox home reconstruction (e577f94), for a later
# revisit. The current agent-sandbox-linux ignores
# SANDBOX_AGENT_DIR_BINDINGS, and $_sandbox_home is unset under the
# restored 07-sandbox.bash, so this block is inert until then.
_sandbox_agent_dir_bindings=(
    "rw:$HOME/git:$HOME/git"
    "rw:$HOME/git:$_sandbox_home/git"
    "rw:$HOME/.config/pi:$HOME/.config/pi"
    "rw:$HOME/.pi:$HOME/.pi"
    "rw:$HOME/.pi:$_sandbox_home/.pi"
)
export SANDBOX_AGENT_DIR_BINDINGS="${_sandbox_agent_dir_bindings[*]}"
