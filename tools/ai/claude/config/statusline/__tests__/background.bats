bats_load_library 'helper'

setup() {
  bats_tmp_dir

  SEGMENT="${OROSHI_ROOT}/tools/ai/claude/config/statusline/segments/background.zsh"

  bats_mock_env OROSHI_FOLDER_CACHE "$BATS_TMP_DIR/cache"
  export SESSION_DIR="$BATS_TMP_DIR/cache/claude/sessions/abc-123"
  mkdir -p "$SESSION_DIR/statusline"

  colors-load-definitions() {
    typeset -gA COLORS
    COLORS[claude-spinoff-background]=2
  }
  icons-load-definitions() {
    typeset -gA ICONS
    ICONS[claude-spinoff-background]=$'ICON '
  }
  bats_mock colors-load-definitions icons-load-definitions
}

# Run the segment for session abc-123 and print REPLY
run_segment() {
  bats_run_zsh "colors-load-definitions; icons-load-definitions; source '$SEGMENT'; getBackgroundSegment abc-123; print -rn -- \$REPLY"
}

@test "shows one blinking colored icon per running background" {
  echo '{"shells":[{"id":"a","status":"running"},{"id":"b","status":"running"}]}' >"$SESSION_DIR/statusline/state.json"

  run_segment
  [[ "$status" -eq 0 ]]
  [[ "$output" == $'\e[5m\e[38;5;2mICON \e[0m\e[0m\e[5m\e[38;5;2mICON \e[0m\e[0m' ]]
}

@test "shows nothing when the shells list is empty" {
  echo '{"shells":[]}' >"$SESSION_DIR/statusline/state.json"

  run_segment
  [[ "$status" -eq 0 ]]
  [[ "$output" == "" ]]
}

@test "shows nothing when the state file is missing" {
  run_segment
  [[ "$status" -eq 0 ]]
  [[ "$output" == "" ]]
}

@test "shows nothing when the state file is invalid" {
  echo 'not json' >"$SESSION_DIR/statusline/state.json"

  run_segment
  [[ "$status" -eq 0 ]]
  [[ "$output" == "" ]]
}
