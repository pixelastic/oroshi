bats_load_library 'helper'

setup() {
  SEGMENT="${OROSHI_ROOT}/tools/ai/claude/config/statusline/segments/threshold.zsh"

  colors-load-definitions() {
    typeset -gA COLORS
    COLORS[claude-threshold-high]=1
    COLORS[claude-threshold-normal]=8
    COLORS[claude-threshold-low]=7
    COLORS[claude-threshold-medium]=3
  }
  bats_mock colors-load-definitions
}

# Source the helper, call it with a value and the three thresholds and print the REPLY
# Usage: threshold_color <value> <low> <medium> <high>
threshold_color() {
  bats_run_zsh "source '$SEGMENT'; getThresholdColor $1 $2 $3 $4; print -r -- \$REPLY"
}

@test "gray below the low threshold" {
  threshold_color 49 50 75 100
  [[ "$output" == "8" ]]
}

@test "white from the low threshold" {
  threshold_color 50 50 75 100
  [[ "$output" == "7" ]]
}

@test "yellow from the medium threshold" {
  threshold_color 75 50 75 100
  [[ "$output" == "3" ]]
}

@test "red from the high threshold" {
  threshold_color 100 50 75 100
  [[ "$output" == "1" ]]
}

@test "defines the thresholds of the cost, messages and tokens segments" {
  bats_run_zsh "source '$SEGMENT'; print -r -- \$COST_LOW \$COST_MEDIUM \$COST_HIGH \$MESSAGES_LOW \$MESSAGES_MEDIUM \$MESSAGES_HIGH \$TOKENS_LOW \$TOKENS_MEDIUM \$TOKENS_HIGH"
  [[ "$output" == "2.5 3.75 5 50 75 100 75000 112500 150000" ]]
}

@test "compares decimals" {
  threshold_color 3.75 2.5 3.75 5
  [[ "$output" == "3" ]]
}
