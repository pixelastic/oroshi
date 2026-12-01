# Statusline cache segment: the prompt cache state, colored from the warm flag and the tokens
# Grey while the cache is warm. A missing flag, as in a new session, is not cold: the cache was never created
# Once cold, white below the low tokens threshold, yellow from low and red from medium (see threshold.zsh)
# A missing or non-numeric token count counts as 0
# Reads the warm flag, not the cache duration, so it works for the 5-minute and the 1-hour cache
# Usage:
# $ getCacheSegment true 200000   # REPLY is the indicator in the grey color
# $ getCacheSegment false 50000   # REPLY is the indicator in the white color
# $ getCacheSegment false 80000   # REPLY is the indicator in the yellow color
# $ getCacheSegment false 120000  # REPLY is the indicator in the red color
# $ getCacheSegment "" 120000     # REPLY is the indicator in the grey color
source "${0:A:h}/threshold.zsh"

function getCacheSegment() {
  local cacheWarm="$1"
  local totalTokens="$2"

  REPLY=""

  colors-load-definitions
  icons-load-definitions

  # Missing or non-numeric tokens count as 0
  [[ "$totalTokens" =~ ^[0-9]+$ ]] || totalTokens=0

  local cacheColor=$COLORS[claude-cache-warm]
  if [[ "$cacheWarm" == "false" ]]; then
    cacheColor=$COLORS[claude-cache-low]
    ((totalTokens >= TOKENS_LOW)) && cacheColor=$COLORS[claude-cache-medium]
    ((totalTokens >= TOKENS_MEDIUM)) && cacheColor=$COLORS[claude-cache-high]
  fi
  REPLY="$(colorize "$ICONS[claude-threshold-cache]" $cacheColor)"
}
