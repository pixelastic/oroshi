# Month file of the Claude cost: the total of the session files of a month, and the limit derived from the previous month
# The limit is the previous month cost per day, times the day of the month (UTC), so it changes once per day
# A past month file is frozen once it was written after the month ended: the first run of the next month rewrites it
# A missing previous month file is built from its session files, with zeros when it has none
# Usage:
# $ __claude-cost-month-write 2026-12          # Writes $OROSHI_FOLDER_STATE/claude/cost/2026-12.json
# $ __claude-cost-month-write --force 2026-12  # Also rewrites the previous month file
setopt local_options bare_glob_qual

source "${0:A:h}/claude-cost-price.zsh"
source "${0:A:h}/claude-cost-file.zsh"

# Write the month file, pricing the stored models of the session files of the month folder again
# A past month with a file is left untouched, unless --force is given
function __claude-cost-month-write() {
  local flagForce
  zparseopts -E -D -- -force=flagForce

  local isForce=${#flagForce}
  local month="$1"
  local costDirectory="${CLAUDE_COST_DIR:-$OROSHI_FOLDER_STATE/claude/cost}"
  local currentMonth="$(date --utc +%Y-%m)"

  # Frozen past month: its file was written after the month ended, so it holds the final total
  # A file written during the month is rewritten once, by the first run of the next month
  if [[ "$month" != "$currentMonth" && -f "$costDirectory/$month.json" && $isForce == 0 ]]; then
    local monthEnd="$(date --utc --date="$month-01 +1 month" +%s)"
    local writtenAt="$(stat --format=%Y "$costDirectory/$month.json")"
    (( writtenAt >= monthEnd )) && return 0
  fi

  local sessionFiles=("$costDirectory/sessions/${month[1,4]}/${month[6,7]}"/*/*.json(N))

  # Without session files, jq would wait on stdin
  local total=0
  local unknownModels="[]"
  if [[ ${#sessionFiles} -gt 0 ]]; then
    total="$(__claude-cost-price-sessions $sessionFiles)"
    unknownModels="$(
      jq \
        --null-input \
        'reduce inputs as $session ({}; . + ($session.models // {}))' \
        $sessionFiles \
        | __claude-cost-price-unknown-models
    )"
  fi

  local daysInMonth="$(date --utc --date="$month-01 +1 month -1 day" +%-d)"
  local dayOfMonth=$daysInMonth
  local dynamicLimit=0

  # The current month compares itself to the previous month, built first when missing
  if [[ "$month" == "$currentMonth" ]]; then
    local previousMonth="$(date --utc --date="$month-01 -1 month" +%Y-%m)"
    __claude-cost-month-write "${flagForce[@]}" "$previousMonth"
    dayOfMonth="$(date --utc +%-d)"
    dynamicLimit="$(
      jq \
        --null-input \
        --argjson dayOfMonth "$dayOfMonth" \
        '(input.perDay // 0) * $dayOfMonth | . * 100 | round / 100' \
        "$costDirectory/$previousMonth.json"
    )"
  fi

  local perDay="$(
    jq \
      --null-input \
      --argjson total "$total" \
      --argjson dayOfMonth "$dayOfMonth" \
      '$total / $dayOfMonth | . * 10000 | round / 10000'
  )"

  jo \
    total="$total" \
    perDay="$perDay" \
    dayOfMonth="$dayOfMonth" \
    dynamicLimit="$dynamicLimit" \
    unknownModels="$unknownModels" \
    | __claude-cost-file-write "$costDirectory/$month.json"
}
