# Anything defined in this file will be accessible in:
# - Interactive shells (just like zshrc)
# - zsh scripts

# Disable the automated loading of compinit in /etc/zsh/zshrc
skip_global_compinit=1

# Persistent runtime state: survives a reboot. Use for anything that must
# outlive the session (session dumps, caches we want to keep, etc).
export OROSHI_FOLDER_STATE="$HOME/local/state"

# Sensitive data (OAuth tokens and clients), one subfolder per service. No agent
# sandbox can reach it. Keep it outside the state folder: Landlock refuses a
# deny inside an allowed folder.
export OROSHI_FOLDER_VAULT="$HOME/local/vault"

# Discardable runtime cache: lives under /tmp, lost on reboot or the system's
# 30-day age cleanup. Use for throw-away runtime files (sockets, beacons, etc).
export OROSHI_FOLDER_CACHE="/tmp/oroshi"

# Also export HOST to the environment. Some tools (like Kitty) will read it.
export HOST

# Define $PATH, adding all scripts from OROSHI_ROOT
typeset -aU path
# Inside the nono sandbox, git and ssh are only reachable through the shims that nono
# prepended to $PATH. Rebuilding $PATH must keep them first, or the real binaries are denied
local nonoShims=(${(M)path:#/tmp/nono-tool-sandbox-*/shims})
source $OROSHI_ROOT/tools/term/zsh/config/path.zsh
oroshi-reload-path $OROSHI_ROOT
path=($nonoShims $path)

# Define $fpath, adding all autoloaded functions from OROSHI_ROOT
typeset -aU fpath
source $OROSHI_ROOT/tools/term/zsh/config/functions/oroshi-reload-fpath.zsh
oroshi-reload-fpath $OROSHI_ROOT

# Allow tests to override functions by sourcing $MOCK_OVERRIDE
function _load_test_mocks() {
  # No mock file to apply
  [[ "$MOCK_OVERRIDE" == "" ]] && return

  # Re-apply mocks after every command so sourced files can't shadow them
  trap 'builtin source "$MOCK_OVERRIDE"' DEBUG
}
_load_test_mocks
