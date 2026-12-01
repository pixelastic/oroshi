bats_load_library 'helper'

setup() {
  bats_tmp_dir

  EN_SPACE=$'\u2002'

  SEGMENT="${OROSHI_ROOT}/tools/ai/claude/config/statusline/segments/tokens.zsh"

  colors-load-definitions() {
    typeset -gA COLORS
    COLORS[claude-threshold-high]=1
    COLORS[claude-threshold-normal]=8
    COLORS[claude-threshold-low]=7
    COLORS[claude-threshold-medium]=3
  }
  icons-load-definitions() {
    typeset -gA ICONS
    ICONS[claude-threshold-tokens]="TOK"$'\u2002'
  }
  bats_mock colors-load-definitions icons-load-definitions
}

# Source the segment, call it with the given token count and print the REPLY
# Usage: tokens_segment <totalTokens>
tokens_segment() {
  bats_run_zsh "colors-load-definitions; source '$SEGMENT'; getTokensSegment $1; print -r -- \$REPLY"
}

@test "puts the tokens icon before the count, formatted with a k suffix" {
  tokens_segment 1000
  [[ "$(bats_strip_ansi "$output")" == "TOK${EN_SPACE}1k" ]]

  tokens_segment 1500
  [[ "$(bats_strip_ansi "$output")" == "TOK${EN_SPACE}1.5k" ]]

  tokens_segment 51000
  [[ "$(bats_strip_ansi "$output")" == "TOK${EN_SPACE}51k" ]]
}

@test "colors gray below 75000 tokens" {
  tokens_segment 74999
  [[ "$output" == *$'\e[38;5;8m'* ]]
}

@test "colors white from 75000 tokens" {
  tokens_segment 75000
  [[ "$output" == *$'\e[38;5;7m'* ]]
}

@test "colors yellow from 112500 tokens" {
  tokens_segment 112499
  [[ "$output" == *$'\e[38;5;7m'* ]]

  tokens_segment 112500
  [[ "$output" == *$'\e[38;5;3m'* ]]
}

@test "colors red from 150000 tokens" {
  tokens_segment 149999
  [[ "$output" == *$'\e[38;5;3m'* ]]

  tokens_segment 150000
  [[ "$output" == *$'\e[38;5;1m'* ]]
}
