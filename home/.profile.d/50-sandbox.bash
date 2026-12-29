# Default the sandbox home to the llm home; an explicit SANDBOX_AGENT_HOME
# from the environment wins.
export SANDBOX_AGENT_HOME="${SANDBOX_AGENT_HOME:-/var/lib/llm}"

_sandbox_home="${SANDBOX_AGENT_HOME:-$HOME}"
export SANDBOX_AGENT_HOME="$_sandbox_home"

_sandbox_agent_env_whitelist=(
    ALTERNATE_EDITOR
    ASDF_DATA_DIR
    CONTEXT_FILE_NAMES
    DISABLE_TELEMETRY
    DISPLAY
    GIT_HOME
    GIT_TERMINAL_PROMPT
    GPG_TTY
    GOOSE_MODEL
    GOOSE_PROVIDER
    GOOSE_RECIPE_PATH
    HOME
    LANG
    LOCAL_LLM_VLLM_HOST
    LOCAL_LLM_VLLM_PORT
    LOCAL_LLM_LLAMACPP_HOST
    LOCAL_LLM_LLAMACPP_PORT
    LOCAL_LLM_LLAMACPP_API_URL
    LOCAL_SERVER_HOST
    MCP_SEARCH_URL
    MC_REPO_DIR
    ORG_ROAM_PI_MEMORY_DEBUG
    ORG_ROAM_PI_MEMORY_TMPDIR
    PATH
    PGDATABASE
    PGHOST
    PGPASSWORD
    PGPORT
    PGUSER
    PI_ACP_ENABLE_EMBEDDED_CONTEXT
    PI_CODING_AGENT_DIR
    PI_CODING_AGENT_SESSION_DIR
    PI_TELEMETRY
    PINENTRY_USER_DATA
    SEARXNG_URL
    SSH_AUTH_SOCK
    USER
    WAYLAND_DISPLAY
    XDG_RUNTIME_DIR
)
export SANDBOX_AGENT_ENV_WHITELIST="${_sandbox_agent_env_whitelist[*]}"

_sandbox_agent_dir_tmpfs_binds=(
    "$_sandbox_home/.config/gh"
    "$_sandbox_home/.ssh"          # tmpfs-hide + whitelist, as today; no BIND needed
)

_sandbox_agent_dir_ro_whitelist=(
    "$_sandbox_home/.tool-versions"
    "$_sandbox_home/.bashrc"
    "$_sandbox_home/.profile"
    "$_sandbox_home/.bash_aliases"
    "$_sandbox_home/.ssh/config"
    "$_sandbox_home/.ssh/authorized_keys"
    "/var/log/journal"
    "/run/log/journal"
    "/usr/lib/systemd"
    "/opt/pi-coding-agent"
)

for _pubkey in "$_sandbox_home/.ssh"/*.pub; do
    [[ -e "$_pubkey" ]] && _sandbox_agent_dir_ro_whitelist+=("$_pubkey")
done
unset _pubkey


_sandbox_agent_dir_rw_whitelist=(
    "$_sandbox_home/.agents"
    "$_sandbox_home/.babashka"
    "$_sandbox_home/.cache/clojure"
    "$_sandbox_home/.config"
    "$_sandbox_home/.deps.clj"
    "$_sandbox_home/.gitlibs"
    "$_sandbox_home/.local/bin"
    "$_sandbox_home/.m2"
    "$_sandbox_home/tmp"
    "$_sandbox_home/.ssh/known_hosts"
)

# _sandbox_agent_dir_bindings: the extra binds, one "rw:source:dest"
# (or "ro:source:dest") entry each. SANDBOX_AGENT_DIR_BINDINGS: the same
# list joined with spaces, which the script reads. Caller $HOME
# binds are the caller's choice: define them in the local
# profile (91-sandbox-local.bash), not here.
_sandbox_agent_dir_bindings=(
    # Example: "rw:$HOME/git:$_sandbox_home/git"
)

_sandbox_agent_socket_whitelist=()

# One primary group only: bwrap takes a single --gid and denies setgroups. Unset = no real
# group. Journal access uses UID ACLs; see init-sandbox-linux.
_sandbox_agent_primary_group=""

_sandbox_agent_gnupg_home="${GNUPGHOME:-$_sandbox_home/.gnupg}"

if [[ -d "$_sandbox_agent_gnupg_home" ]]; then
    _sandbox_agent_dir_tmpfs_binds+=("$_sandbox_agent_gnupg_home")
    _sandbox_agent_dir_ro_whitelist+=(
        "$_sandbox_agent_gnupg_home/pubring.kbx"
        "$_sandbox_agent_gnupg_home/trustdb.gpg"
        "$_sandbox_agent_gnupg_home/gpg.conf"
        "$_sandbox_agent_gnupg_home/gpg-agent.conf"
        "$_sandbox_agent_gnupg_home/common.conf"
        "$_sandbox_agent_gnupg_home/private-keys-v1.d"
    )
    _sandbox_agent_socket_whitelist=(
        "$_sandbox_agent_gnupg_home/S.gpg-agent"
        "$_sandbox_agent_gnupg_home/S.gpg-agent.browser"
        "$_sandbox_agent_gnupg_home/S.gpg-agent.extra"
        "$_sandbox_agent_gnupg_home/S.gpg-agent.ssh"
        "$_sandbox_agent_gnupg_home/S.keyboxd"
        "$_sandbox_agent_gnupg_home/S.dirmngr"
    )
fi

export SANDBOX_AGENT_DIR_BINDINGS="${_sandbox_agent_dir_bindings[*]}"
export SANDBOX_AGENT_DIR_TMPFS_BINDS="${_sandbox_agent_dir_tmpfs_binds[*]}"
export SANDBOX_AGENT_DIR_RO_WHITELIST="${_sandbox_agent_dir_ro_whitelist[*]}"
export SANDBOX_AGENT_DIR_RW_WHITELIST="${_sandbox_agent_dir_rw_whitelist[*]}"
export SANDBOX_AGENT_SOCKET_WHITELIST="${_sandbox_agent_socket_whitelist[*]}"
export SANDBOX_AGENT_PRIMARY_GROUP="${_sandbox_agent_primary_group:-}"
