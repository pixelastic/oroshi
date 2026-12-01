bats_load_library 'helper'

setup() {
  bats_tmp_dir
  export TRANSCRIPT="$BATS_TMP_DIR/transcript.jsonl"

  SEGMENT="${OROSHI_ROOT}/tools/ai/claude/config/statusline/segments/messages.zsh"

  colors-load-definitions() {
    typeset -gA COLORS
    COLORS[claude-threshold-high]=1
    COLORS[claude-threshold-normal]=8
    COLORS[claude-threshold-low]=7
    COLORS[claude-threshold-medium]=3
  }
  icons-load-definitions() {
    typeset -gA ICONS
    ICONS[claude-threshold-messages]="MSG"$'\u2002'
  }
  bats_mock colors-load-definitions icons-load-definitions
}

# Write an assistant transcript entry for the given request identifier
add_call() {
  jo type=assistant requestId="$1" >>"$TRANSCRIPT"
}

# Write a compaction boundary transcript entry
add_boundary() {
  jo type=system subtype=compact_boundary >>"$TRANSCRIPT"
}

# Write the given number of distinct model calls, named after the given prefix
add_calls() {
  local prefix="$1"
  local total="$2"
  for index in $(seq 1 "$total"); do
    add_call "$prefix-$index"
  done
}

# Print the message count of the given transcript
run_count() {
  bats_run_zsh "source '$SEGMENT'; _getMessageCount '$1'"
}

# Run the segment on the given transcript and print REPLY
run_segment() {
  bats_run_zsh "colors-load-definitions; source '$SEGMENT'; getMessagesSegment '$1'; print -rn -- \$REPLY"
}

@test "counts one model call once when it has several entries" {
  add_call req-1
  add_call req-1
  add_call req-1
  add_call req-2

  run_count "$TRANSCRIPT"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "2" ]]
}

@test "counts all calls when there is no boundary" {
  add_calls before 3

  run_count "$TRANSCRIPT"
  [[ "$output" == "3" ]]
}

@test "counts only the calls after the last of several boundaries" {
  add_calls first 4
  add_boundary
  add_calls second 3
  add_boundary
  add_call third-1
  add_call third-2

  run_count "$TRANSCRIPT"
  [[ "$output" == "2" ]]
}

@test "counts 0 right after a boundary" {
  add_calls before 3
  add_boundary

  run_count "$TRANSCRIPT"
  [[ "$output" == "0" ]]
}

@test "ignores entries that are not assistant entries" {
  add_call req-1
  jo type=user requestId=req-2 >>"$TRANSCRIPT"

  run_count "$TRANSCRIPT"
  [[ "$output" == "1" ]]
}

@test "returns 0 for an empty file" {
  : >"$TRANSCRIPT"

  run_count "$TRANSCRIPT"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "0" ]]
}

@test "returns 0 for a missing file" {
  run_count "$BATS_TMP_DIR/missing.jsonl"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "0" ]]
}

@test "shows 0 when the transcript is missing" {
  run_segment "$BATS_TMP_DIR/missing.jsonl"
  [[ "$status" -eq 0 ]]
  [[ "$output" == $'\e[38;5;8mMSG'$'\u2002'0$'\e[0m' ]]
}

@test "shows 0 right after a compaction" {
  add_calls before 3
  add_boundary

  run_segment "$TRANSCRIPT"
  [[ "$output" == $'\e[38;5;8mMSG'$' '$'0\e[0m' ]]
}

# Assert that the given number of calls renders in the given color code
# Usage: assert_count_color <count> <color>
assert_count_color() {
  : >"$TRANSCRIPT"
  add_calls call "$1"
  run_segment "$TRANSCRIPT"
  [[ "$output" == $'\e[38;5;'"$2"$'mMSG '"$1"$'\e[0m' ]]
}

@test "colors gray below 50 messages" {
  assert_count_color 49 8
}

@test "colors white from 50 messages" {
  assert_count_color 50 7
}

@test "colors yellow from 75 messages" {
  assert_count_color 74 7
  assert_count_color 75 3
}

@test "colors red from 100 messages" {
  assert_count_color 99 3
  assert_count_color 100 1
}
