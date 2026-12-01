# Statusline cache segment: the prompt cache state, in the alert color when cold
# Reads the warm flag only, so it works for the 5-minute and the 1-hour cache
# Usage:
# $ getCacheSegment true   # REPLY is the indicator in the normal color
# $ getCacheSegment false  # REPLY is the indicator in the alert color
# $ getCacheSegment ""     # REPLY is empty
function getCacheSegment() {
  local cacheWarm="$1"

  REPLY=""

  colors-load-definitions
  icons-load-definitions

  # Neither warm nor cold: no segment, so no false alert
  [[ "$cacheWarm" != "true" && "$cacheWarm" != "false" ]] && return 0

  local cacheColor=$COLORS[claude-contextNormal]
  [[ "$cacheWarm" == "false" ]] && cacheColor=$COLORS[claude-alert]
  REPLY="$(colorize "$ICONS[claude-cache]" $cacheColor)"
}
