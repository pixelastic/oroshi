bats_load_library 'helper'

setup() {
  bats_tmp_dir
  export TRANSCRIPT="$BATS_TMP_DIR/transcript.jsonl"

  SEGMENT="${OROSHI_ROOT}/tools/ai/claude/config/statusline/segments/messages.zsh"

  colors-load-definitions() {
    typeset -gA COLORS
    COLORS[claude-alert]=1
    COLORS[claude-contextNormal]=8
  }
  bats_mock colors-load-definitions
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

@test "shows the count in the normal color at 100 messages" {
  add_calls call 100

  run_segment "$TRANSCRIPT"
  [[ "$output" == $'\e[38;5;8m100msg\e[0m' ]]
}

@test "shows the count in the alert color at 101 messages" {
  add_calls call 101

  run_segment "$TRANSCRIPT"
  [[ "$output" == $'\e[38;5;1m101msg\e[0m' ]]
}

@test "shows nothing when there is no message" {
  run_segment "$BATS_TMP_DIR/missing.jsonl"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "" ]]
}
