# Anything defined in this file will be accessible in:
# - Interactive shells (just like zshrc)
# - zsh scripts

# Disable the automated loading of compinit in /etc/zsh/zshrc
skip_global_compinit=1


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
