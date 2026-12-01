# Statusline tokens segment: the tokens icon followed by the tokens used
# The color follows the thresholds below, in tokens
# Usage:
# $ getTokensSegment 51000  # REPLY is the icon followed by "51k"
source "${0:A:h}/threshold.zsh"
TOKENS_LOW=75000
TOKENS_MEDIUM=112500
TOKENS_HIGH=150000

function getTokensSegment() {
  local totalTokens="$1"

  icons-load-definitions

  local tokensKRaw=$(printf "%.1f" $((totalTokens / 1000.0)))
  local tokensK="${tokensKRaw%\.0}k"

  getThresholdColor "$totalTokens" $TOKENS_LOW $TOKENS_MEDIUM $TOKENS_HIGH
  REPLY="$(colorize "$ICONS[claude-tokens]${tokensK}" $REPLY)"
}
