bats_load_library 'helper'

setup() {
  bats_tmp_dir

  SEGMENT="${OROSHI_ROOT}/tools/ai/claude/config/statusline/segments/cost.zsh"

  colors-load-definitions() {
    typeset -gA COLORS
    COLORS[claude-threshold-high]=1
    COLORS[claude-threshold-normal]=8
    COLORS[claude-threshold-low]=7
    COLORS[claude-threshold-medium]=3
  }
  icons-load-definitions() {
    typeset -gA ICONS
    ICONS[claude-threshold-cost]="COST"
  }
  bats_mock colors-load-definitions icons-load-definitions
}

# Source the segment, call it with the given cost and print the REPLY
cost_segment() {
  bats_run_zsh "colors-load-definitions; source '$SEGMENT'; getCostSegment $1; print -r -- \$REPLY"
}

@test "puts the cost icon before the cost in dollars" {
  cost_segment 0.05
  [[ "$status" -eq 0 ]]
  [[ "$(bats_strip_ansi "$output")" == "COST0.05" ]]
}

@test "drops the trailing zeros" {
  cost_segment 0
  [[ "$(bats_strip_ansi "$output")" == "COST0" ]]

  cost_segment 1.5
  [[ "$(bats_strip_ansi "$output")" == "COST1.5" ]]

  cost_segment 10
  [[ "$(bats_strip_ansi "$output")" == "COST10" ]]
}

@test "colors gray below 2.5 dollars" {
  cost_segment 2.49
  [[ "$output" == *$'\e[38;5;8m'* ]]
}

@test "colors white from 2.5 dollars" {
  cost_segment 2.5
  [[ "$output" == *$'\e[38;5;7m'* ]]
}

@test "colors yellow from 3.75 dollars" {
  cost_segment 3.74
  [[ "$output" == *$'\e[38;5;7m'* ]]

  cost_segment 3.75
  [[ "$output" == *$'\e[38;5;3m'* ]]
}

@test "colors red from 5 dollars" {
  cost_segment 4.99
  [[ "$output" == *$'\e[38;5;3m'* ]]

  cost_segment 5
  [[ "$output" == *$'\e[38;5;1m'* ]]
}
