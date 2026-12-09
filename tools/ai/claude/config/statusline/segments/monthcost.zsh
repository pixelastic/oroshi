# Statusline month cost segment: the Claude cost of the current month (UTC) and its dynamic limit, rounded to whole dollars
# Grey while the exact total is not above the exact limit, white once it is (the first threshold color)
# It reads the month file written by claude-cost and never computes anything
# Every render starts `claude-cost --sync` in the background, which refreshes the month file for the next render
# Nothing is rendered when the month file does not exist
# Usage:
# $ getMonthCostSegment  # REPLY is "142 / 150"
zmodload zsh/datetime

function getMonthCostSegment() {
  REPLY=""

  # Detached and silent, so the render never waits for it: the debounce makes most calls free
  claude-cost --sync </dev/null >/dev/null 2>&1 &!

  local costDirectory="${CLAUDE_COST_DIR:-$OROSHI_FOLDER_STATE/claude/cost}"

  # The month file is named after the UTC month
  local TZ=UTC
  local month
  strftime -s month %Y-%m $EPOCHSECONDS

  # No month file yet
  [[ ! -f "$costDirectory/$month.json" ]] && return 0

  # Rounded for display, compared exact: 149.6 against 149.5 is over although both show 150
  local raw="$(
    jq \
      --raw-output \
      '
        (.dynamicLimit // 0) as $limit
        | ((.unknownModels // []) | length > 0) as $hasUnknownModels
        | [(.total | round), ($limit | round), (.total > $limit), $hasUnknownModels]
        | map(tostring)
        | join("▮")
      ' \
      "$costDirectory/$month.json"
  )"
  local fields=(${(@ps/▮/)raw})
  local total=$fields[1]
  local limit=$fields[2]
  local isOver=$fields[3]
  local hasUnknownModels=$fields[4]

  colors-load-definitions

  local color=$COLORS[claude-nextCost]
  [[ "$isOver" == "true" ]] && color=$COLORS[claude-threshold-low]

  # A model without price costs 0, so the total may be under-reported
  local mark=""
  [[ "$hasUnknownModels" == "true" ]] && mark="?"

  REPLY="$(colorize "$total$mark / $limit" $color)"
}
