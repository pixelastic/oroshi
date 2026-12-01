# Statusline context segment: context badge followed by the token budget, in the alert color above 150k tokens
# Usage:
# $ getContextSegment --total-tokens 51000 --current-dir "$PWD"
ALERT_TOKENS=150000

function getContextSegment() {
  zparseopts -E -D \
    -total-tokens:=flagTotalTokens \
    -current-dir:=flagCurrentDir

  local totalTokens=${flagTotalTokens[2]}
  local currentDir=${flagCurrentDir[2]}

  colors-load-definitions

  # Context budget
  local tokensKRaw=$(printf "%.1f" $((totalTokens / 1000.0)))
  local tokensK="${tokensKRaw%\.0}k"
  local contextColor=$COLORS[claude-contextNormal]
  ((totalTokens > ALERT_TOKENS)) && contextColor=$COLORS[claude-alert]
  REPLY="$(colorize "${tokensK}" $contextColor)"

  # Context badge, when the directory belongs to a project
  local displayBadge="$(context-badge "$currentDir")"

  # Without a badge, the token budget stands alone
  [[ "$displayBadge" == "" ]] && return 0

  REPLY="${displayBadge}"$'\u00a0'"${REPLY}"
}
