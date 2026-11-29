# Render a Mermaid file into a themed png
# Usage:
# $ mmd-to-png <input> <output>
function mmd-to-png() {
  local libFolder="${functions_source[$0]:A:h}"
  source "$libFolder/mmd-to-svg.zsh"
  source "$libFolder/svg-to-png.zsh"

  # Render the svg in a temp folder so an svg next to the source is never touched
  local temporaryDirectory="$(mktemp --directory)"
  local temporarySvg="$temporaryDirectory/diagram.svg"

  mmd-to-svg "$1" "$temporarySvg" &&
  svg-to-png "$temporarySvg" "$2"
  local exitCode=$?

  rm --recursive --force "$temporaryDirectory"
  return $exitCode
}
