bats_load_library 'helper'

setup() {
  bats_tmp_dir

  SEGMENT="${OROSHI_ROOT}/tools/ai/claude/config/statusline/segments/nextcost.zsh"

  colors-load-definitions() {
    typeset -gA COLORS
    COLORS[claude-nextCost]=60
  }
  bats_mock colors-load-definitions
}

# Source the segment, call it with the model id, tokens and warm flag and print the REPLY
# Usage: next_cost_segment <modelId> <totalTokens> <cacheWarm>
next_cost_segment() {
  bats_run_zsh "colors-load-definitions; source '$SEGMENT'; getNextCostSegment '$1' '$2' '$3'; print -r -- \$REPLY"
}

@test "prices the history at the cache read price when the cache is warm" {
  next_cost_segment claude-sonnet-5-5 84000 true
  [[ "$status" -eq 0 ]]
  [[ "$(bats_strip_ansi "$output")" == "(+0.017)" ]]
}

@test "prices the history at the cache write price when the cache is cold" {
  next_cost_segment claude-sonnet-5-5 84000 false
  [[ "$(bats_strip_ansi "$output")" == "(+0.21)" ]]
}

@test "prices the history at the cache write price when the warm flag is missing" {
  next_cost_segment claude-sonnet-5-5 84000 ""
  [[ "$(bats_strip_ansi "$output")" == "(+0.21)" ]]
}

@test "uses the price of each supported model" {
  next_cost_segment claude-haiku-4-5 100000 false
  [[ "$(bats_strip_ansi "$output")" == "(+0.125)" ]]

  next_cost_segment claude-opus-5-5 100000 true
  [[ "$(bats_strip_ansi "$output")" == "(+0.02)" ]]

  next_cost_segment claude-fable-5-1 100000 true
  [[ "$(bats_strip_ansi "$output")" == "(+0.025)" ]]
}

@test "matches a model id that has a suffix" {
  next_cost_segment "claude-haiku-4-5-20251001" 100000 false
  [[ "$(bats_strip_ansi "$output")" == "(+0.125)" ]]

  next_cost_segment "claude-sonnet-5-5[1m]" 84000 true
  [[ "$(bats_strip_ansi "$output")" == "(+0.017)" ]]
}

@test "renders in the next cost color" {
  next_cost_segment claude-sonnet-5-5 84000 true
  [[ "$output" == *$'\e[38;5;60m'* ]]
}

@test "renders nothing for an unknown model" {
  next_cost_segment claude-unknown-9 84000 true
  [[ "$status" -eq 0 ]]
  [[ "$output" == "" ]]
}

@test "renders nothing without a model id" {
  next_cost_segment "" 84000 true
  [[ "$output" == "" ]]
}

@test "renders nothing without tokens" {
  next_cost_segment claude-sonnet-5-5 0 true
  [[ "$output" == "" ]]

  next_cost_segment claude-sonnet-5-5 "" true
  [[ "$output" == "" ]]

  next_cost_segment claude-sonnet-5-5 abc true
  [[ "$output" == "" ]]
}
