# Statusline cost segment: the dollar icon followed by the session cost in dollars
# The color follows the thresholds of threshold.zsh, in dollars
# Usage:
# $ getCostSegment 0.05  # REPLY is the icon followed by "0.05"
# $ getCostSegment 1.5   # REPLY is the icon followed by "1.5"
source "${0:A:h}/threshold.zsh"

function getCostSegment() {
  local totalCost="$1"

  icons-load-definitions

  # Two decimals, without trailing zeros
  local costRaw=$(printf "%.2f" "$totalCost")
  local cost="${costRaw%0}"
  cost="${cost%0}"
  cost="${cost%.}"

  getThresholdColor "$totalCost" $COST_LOW $COST_MEDIUM $COST_HIGH
  REPLY="$(colorize "$ICONS[claude-threshold-cost]${cost}" $REPLY)"
}
