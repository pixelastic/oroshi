# Statusline month cost segment: the Claude cost of the current month (UTC), rounded to whole dollars, in grey
# It reads the month file written by claude-cost and never computes anything
# Nothing is rendered when the month file does not exist
# Usage:
# $ getMonthCostSegment  # REPLY is "142"
zmodload zsh/datetime

function getMonthCostSegment() {
  REPLY=""

  local costDirectory="${CLAUDE_COST_DIR:-$HOME/.local/state/claude/cost}"

  # The month file is named after the UTC month
  local TZ=UTC
  local month
  strftime -s month %Y-%m $EPOCHSECONDS

  # No month file yet
  [[ ! -f "$costDirectory/$month.json" ]] && return 0

  local total="$(jq --raw-output '.total | round' "$costDirectory/$month.json")"

  colors-load-definitions

  REPLY="$(colorize "$total" $COLORS[claude-nextCost])"
}
