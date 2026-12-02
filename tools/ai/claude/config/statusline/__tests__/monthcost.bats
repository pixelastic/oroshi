bats_load_library 'helper'

setup() {
  bats_tmp_dir

  SEGMENT="${OROSHI_ROOT}/tools/ai/claude/config/statusline/segments/monthcost.zsh"
  export CLAUDE_COST_DIR="$BATS_TMP_DIR/cost"
  MONTH_FILE="$CLAUDE_COST_DIR/$(date --utc +%Y-%m).json"

  colors-load-definitions() {
    typeset -gA COLORS
    COLORS[claude-nextCost]=60
    COLORS[claude-threshold-low]=7
  }

  # The segment starts a background synchronization at every render: never the real one
  claude-cost() { :; }
  bats_mock colors-load-definitions claude-cost
}

# Source the segment, call it and print the REPLY
month_cost_segment() {
  bats_run_zsh "colors-load-definitions; source '$SEGMENT'; getMonthCostSegment; print -r -- \$REPLY"
}

# Write a month file
# Usage: write_month_file <total> <dynamicLimit>
write_month_file() {
  mkdir -p "$CLAUDE_COST_DIR"
  jo total="$1" dynamicLimit="$2" >"$MONTH_FILE"
}

@test "renders total and limit rounded to whole dollars, in grey under the limit" {
  write_month_file 141.6 150
  month_cost_segment
  [[ "$status" -eq 0 ]]
  [[ "$(bats_strip_ansi "$output")" == "142 / 150" ]]
  [[ "$output" == *$'\e[38;5;60m'* ]]
}

@test "renders in white over the limit" {
  write_month_file 160 150
  month_cost_segment
  [[ "$(bats_strip_ansi "$output")" == "160 / 150" ]]
  [[ "$output" == *$'\e[38;5;7m'* ]]
}

@test "compares exact values, not rounded ones" {
  write_month_file 149.6 149.5
  month_cost_segment
  [[ "$(bats_strip_ansi "$output")" == "150 / 150" ]]
  [[ "$output" == *$'\e[38;5;7m'* ]]
}

@test "renders in grey when the total equals the limit" {
  write_month_file 150 150
  month_cost_segment
  [[ "$output" == *$'\e[38;5;60m'* ]]
}

@test "renders 142 / 0 in white with a limit of 0" {
  write_month_file 142 0
  month_cost_segment
  [[ "$(bats_strip_ansi "$output")" == "142 / 0" ]]
  [[ "$output" == *$'\e[38;5;7m'* ]]
}

@test "renders nothing without a month file" {
  month_cost_segment
  [[ "$status" -eq 0 ]]
  [[ "$output" == "" ]]
}

@test "renders a ? after the total when unknownModels is not empty" {
  mkdir -p "$CLAUDE_COST_DIR"
  jo total=141.6 dynamicLimit=150 unknownModels="$(jo -a claude-unknown-9)" >"$MONTH_FILE"
  month_cost_segment
  [[ "$(bats_strip_ansi "$output")" == "142? / 150" ]]
  [[ "$output" == *$'\e[38;5;60m'* ]]
}

@test "renders no ? when unknownModels is empty" {
  mkdir -p "$CLAUDE_COST_DIR"
  jo total=141.6 dynamicLimit=150 unknownModels="$(jo -a)" >"$MONTH_FILE"
  month_cost_segment
  [[ "$(bats_strip_ansi "$output")" == "142 / 150" ]]
}

@test "starts the synchronization in the background without waiting for it" {
  claude-cost() {
    sleep 2
    print -r -- "$*" >"$BATS_TMP_DIR/sync-args"
  }
  bats_mock claude-cost

  local start="$EPOCHREALTIME"
  month_cost_segment
  local elapsed="$(bc <<<"$EPOCHREALTIME - $start")"

  [[ "$status" -eq 0 ]]
  [[ "$(bc <<<"$elapsed < 1.5")" == "1" ]]
  [[ ! -f "$BATS_TMP_DIR/sync-args" ]]

  # The detached synchronization finishes on its own
  local attempts=0
  until [[ -f "$BATS_TMP_DIR/sync-args" || $attempts -ge 60 ]]; do
    sleep 0.1
    attempts=$((attempts + 1))
  done
  [[ "$(<"$BATS_TMP_DIR/sync-args")" == "--sync" ]]
}
