bats_load_library 'helper'

setup() {
  bats_tmp_dir

  NBSP=$'\u00a0'

  SEGMENT="${OROSHI_ROOT}/tools/ai/claude/config/statusline/segments/context.zsh"

  colors-load-definitions() {
    typeset -gA COLORS
    COLORS[claude-alert]=1
    COLORS[claude-contextNormal]=8
  }
  context-badge() { [[ "$1" == "/some/dir" ]] && echo "BADGE"; }
  bats_mock colors-load-definitions context-badge
}

# Source the segment, call it with the given named arguments and print the REPLY
# Usage: context_segment <totalTokens> [currentDir]
context_segment() {
  bats_run_zsh "colors-load-definitions; source '$SEGMENT'; getContextSegment --total-tokens $1 --current-dir '${2:-/other/dir}'; print -r -- \$REPLY"
}

@test "formats tokens with a k suffix" {
  context_segment 1000
  [[ "$(bats_strip_ansi "$output")" == "1k" ]]

  context_segment 1500
  [[ "$(bats_strip_ansi "$output")" == "1.5k" ]]

  context_segment 51000
  [[ "$(bats_strip_ansi "$output")" == "51k" ]]
}

@test "colors normal at 150000 tokens" {
  context_segment 150000
  [[ "$output" == *$'\e[38;5;8m'* ]]
  [[ "$output" != *$'\e[38;5;1m'* ]]
}

@test "colors alert at 150001 tokens" {
  context_segment 150001
  [[ "$output" == *$'\e[38;5;1m'* ]]
  [[ "$output" != *$'\e[38;5;8m'* ]]
}

@test "puts the context badge before the tokens, joined by a no-break space" {
  context_segment 51000 /some/dir
  [[ "$status" -eq 0 ]]
  [[ "$(bats_strip_ansi "$output")" == "BADGE${NBSP}51k" ]]
}

@test "writes only the tokens when the badge is empty" {
  context_segment 51000 /other/dir
  [[ "$(bats_strip_ansi "$output")" == "51k" ]]
}
