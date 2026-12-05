# Fix files via prettier --write
# Usage:
# $ prettier-fix file.vue                                             # Prettier infers the parser
# $ prettier-fix --parser json file.json                              # Fix in-place
# $ prettier-fix --parser json file.json --original-path /real/path   # Config from real path
# $ prettier-fix --global --parser xml file.xml                       # Force the oroshi install + config
source "${0:A:h}/prettier-helpers.zsh"

function prettier-fix() {
  setopt local_options err_return

  zparseopts -E -D \
    -parser:=flagParser \
    -original-path:=flagOriginalPath \
    -global=flagGlobal

  local parser=${flagParser[2]}
  local originalPath=${flagOriginalPath[2]}
  local isGlobal=${#flagGlobal}

  # --original-path is single-file only
  if [[ $originalPath != "" && $# -gt 1 ]]; then
    echoerr "Error: --original-path can only be used with a single file"
    return 1
  fi

  # --global forces the oroshi install + config, ignoring any project-local resolution
  local projectRoot=""
  if [[ $isGlobal -eq 0 ]]; then
    # Resolve config from original path or first file
    local configDirectory="${1:a:h}"
    [[ $originalPath != "" ]] && configDirectory="${originalPath:h}"

    # Set project root to the top-level yarn root (if present)
    local yarnRoot="$(yarn-root $configDirectory --force)"
    [[ $yarnRoot != "" ]] && projectRoot="$yarnRoot"
  fi

  local prettierBin="$(__prettier-binary "$projectRoot")"
  local configFile="$(__prettier-config "$projectRoot")"

  local prettierArgs=(
    --config "$configFile"
    --ignore-path=
    --write
  )

  # Without --parser, prettier infers it from the file extension and config
  [[ $parser != "" ]] && prettierArgs+=(--parser "$parser")

  # Hide the list of formatted files, but keep errors visible
  $prettierBin ${prettierArgs[@]} "$@" >/dev/null
}
