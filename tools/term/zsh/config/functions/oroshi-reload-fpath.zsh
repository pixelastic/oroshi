# Rebuild $fpath and autoloaded functions from the given root's autoload dirs
# (and from the autoload dirs of its private submodule, when present)
# WARNING: Make a copy of this file before editing it.
# WARNING: As it is sourced by zshenv, ALL scripts will run it (including prompts).
# Any error or output can have consequences.
# Usage:
# $ oroshi-reload-fpath            # Reload from current $OROSHI_ROOT
# $ oroshi-reload-fpath [root]     # Reload from given root's tools/term/zsh/config/
declare -A OROSHI_AUTOLOADED_FUNCTIONS
declare -A OROSHI_AUTOLOADED_FUNCTIONS_BACKUP
declare -a OROSHI_AUTOLOADED_FPATH

function oroshi-reload-fpath() {
  # Absolute path: $PATH may not be built yet
  source $OROSHI_ROOT/scripts/bin/source/help-check || return 0
  setopt local_options bare_glob_qual
  local rootPath="$OROSHI_ROOT"
  # If a root is provided, use it instead
  [[ "$1" != "" ]] && rootPath="$1"
  local configPath="$rootPath/tools/term/zsh/config"
  local privateConfigPath="$rootPath/private/tools/term/zsh/config"

  # Remove previously tracked fpath dirs to allow clean replacement
  local dir
  for dir in $OROSHI_AUTOLOADED_FPATH; do
    fpath=(${fpath:#$dir})
  done
  OROSHI_AUTOLOADED_FPATH=()

  # Autoload functions {{{
  OROSHI_AUTOLOADED_FUNCTIONS_BACKUP=(${(kv)OROSHI_AUTOLOADED_FUNCTIONS})
  OROSHI_AUTOLOADED_FUNCTIONS=()

  # List everything under ./autoload, never entering __ directories
  local -a autoloadItems=()
  function _oroshiWalkAutoload() {
    local entry
    for entry in $1/*(N); do
      [[ ${entry:t} == __* ]] && continue
      autoloadItems+=($entry)
      [[ -d $entry && ! -L $entry ]] && _oroshiWalkAutoload $entry
    done
  }
  _oroshiWalkAutoload $configPath/functions/autoload
  # The private submodule has the same layout, and may be absent
  _oroshiWalkAutoload $privateConfigPath/functions/autoload
  unfunction _oroshiWalkAutoload

  # Lazy loading all functions saved in ./autoload
  for item in $autoloadItems; do
    # If it's a folder, we add it to fpath, so zsh knows where to look
    if [[ -d $item ]]; then
      # Skip all directories starting with __
      [[ $item == */__* ]] && continue

      fpath+=($item)
      OROSHI_AUTOLOADED_FPATH+=($item)
      continue
    fi

    # Skip files inside __ directories (tests, libs, etc.)
    [[ $item == */__* ]] && continue

    # Skip files with an extension (docs, configs, etc.)
    [[ "${item:e}" != "" ]] && continue

    # If it's a file, we autoload it.
    local functionName="${item:t}"

    # If was already loaded, we unload it, so sourcing this file is idempotent
    if [[ $OROSHI_AUTOLOADED_FUNCTIONS_BACKUP[$functionName] == "1" ]]; then
      unfunction $functionName
    fi

    # Mark it as autoload
    autoload -Uz $functionName
    OROSHI_AUTOLOADED_FUNCTIONS[$functionName]="1"
  done

  # Also add completion/compdef to fpath so completion functions survive worktree deletion
  local compdefDirectory="$configPath/completion/compdef"
  if [[ -d "$compdefDirectory" ]]; then
    fpath+=("$compdefDirectory")
    OROSHI_AUTOLOADED_FPATH+=("$compdefDirectory")
  fi
}
