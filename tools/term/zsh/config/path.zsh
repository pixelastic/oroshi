# Rebuild $PATH from the given root's scripts/bin/ subdirectories
# Usage:
# $ oroshi-reload-path            # Uses $OROSHI_ROOT
# $ oroshi-reload-path [root]     # Uses given root instead
function oroshi-reload-path() {
  # Absolute path: $PATH is not built yet, as this function builds it
  source $OROSHI_ROOT/scripts/bin/source/help-check || return 0
  local root="${1:-$OROSHI_ROOT}"

  # Build the list of subdirs in ./scripts/bin
  local localBinariesPath=()
  for directory in $root/scripts/bin/**/; do
    # Skip all directories starting with __
    [[ $directory == */__* ]] && continue
    # As well as node_modules added by zx
    [[ $directory == */node_modules* ]] && continue

    localBinariesPath+=(${directory:0:-1})
  done

  # Node
  if [[ -f ~/.nvm/alias/default ]]; then
    local nodeBinariesPath=$OROSHI_FOLDER_STATE/node/bin
  fi

  # Python
  if [[ -d ~/.pyenv/ ]]; then
    # The default python version to use is the one saved in ~/.pyenv/version Note:
    # The default method of using pyenv is relying on its shims, but they spawn so
    # many wrapped bash shell scripts that using them adds 1-2 seconds delay to
    # each python command. Instead, we specifically add the binaries from the
    # current version to the PATH
    local defaultPythonVersion="$(<~/.pyenv/version)"
    local pythonBinariesPath=$HOME/.pyenv/versions/${defaultPythonVersion}/bin
  fi

  # Go
  if [[ -d ~/.gvm/gos ]]; then
    eval "$(grep 'gvm_go_name=' ~/.gvm/environments/default 2>/dev/null)"
    local goBinariesPath=~/.gvm/gos/${gvm_go_name}/bin
  fi

  path=(
    # Local binaries
    $root/private/scripts/bin/local/$HOST

    # Private binaries
    $root/private/scripts/bin

    # Private sourced helpers (secret-require)
    $root/private/scripts/bin/source

    # Secret helpers
    $root/private/secrets/bin

    # Custom binaries
    $localBinariesPath

    # Installed binaries
    ~/local/bin
    ~/.local/bin
    ~/local/opt/fzf/bin

    # Language binaries
    $nodeBinariesPath
    ~/.rbenv/bin
    ~/.rbenv/shims
    ~/.pyenv/bin
    $pythonBinariesPath
    $goBinariesPath
    ~/.cargo/bin

    # System paths
    # (Check /etc/environment for the exact list)
    /usr/local/sbin
    /usr/local/bin
    /usr/sbin
    /usr/bin
    /sbin
    /bin
    /usr/games
    /usr/local/games
    /snap/bin
  )
}
