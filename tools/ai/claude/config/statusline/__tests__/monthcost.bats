bats_load_library 'helper'

setup() {
  bats_tmp_dir

  SEGMENT="${OROSHI_ROOT}/tools/ai/claude/config/statusline/segments/monthcost.zsh"
  export CLAUDE_COST_DIR="$BATS_TMP_DIR/cost"
  MONTH_FILE="$CLAUDE_COST_DIR/$(date --utc +%Y-%m).json"

  colors-load-definitions() {
    typeset -gA COLORS
    COLORS[claude-nextCost]=60
  }
  bats_mock colors-load-definitions
}

# Source the segment, call it and print the REPLY
month_cost_segment() {
  bats_run_zsh "colors-load-definitions; source '$SEGMENT'; getMonthCostSegment; print -r -- \$REPLY"
}

@test "renders the month total rounded to whole dollars, in grey" {
  mkdir -p "$CLAUDE_COST_DIR"
  echo '{"total":141.6}' >"$MONTH_FILE"
  month_cost_segment
  [[ "$status" -eq 0 ]]
  [[ "$(bats_strip_ansi "$output")" == "142" ]]
  [[ "$output" == *$'\e[38;5;60m'* ]]
}

@test "renders nothing without a month file" {
  month_cost_segment
  [[ "$status" -eq 0 ]]
  [[ "$output" == "" ]]
}
