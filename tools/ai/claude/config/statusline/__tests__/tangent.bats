bats_load_library 'helper'

setup() {
  bats_tmp_dir
  bats_mock_env OROSHI_FOLDER_STATE "$BATS_TMP_DIR/state"
  bats_disable_worktree_aware

  SEGMENT="${OROSHI_ROOT}/tools/ai/claude/config/statusline/segments/tangent.zsh"
  STATE_DIR="$BATS_TMP_DIR/state/tangent"

  colors-load-definitions() {
    typeset -gA COLORS
    COLORS[text]=15
    COLORS[claude-spinoff-tangent-icon]=226
  }
  icons-load-definitions() {
    typeset -gA ICONS
    ICONS[claude-spinoff-tangent]="TAN"
  }
  bats_mock colors-load-definitions icons-load-definitions
}

# Create a tangent folder with the given status: <session> <slug> <status>
make_tangent() {
  mkdir -p "$STATE_DIR/$1/$2"
  echo "$3" >"$STATE_DIR/$1/$2/status.txt"
}

# Run the segment for the given session and print REPLY
run_segment() {
  bats_run_zsh "colors-load-definitions; icons-load-definitions; source '$SEGMENT'; getTangentSegment $1; print -rn -- \$REPLY"
}

@test "renders one yellow icon per open tangent" {
  make_tangent main-1 first open
  make_tangent main-1 second open

  run_segment main-1
  [[ "$status" -eq 0 ]]
  [[ "$output" == $'\e[5m\e[38;5;226mTAN\e[0m\e[0m\e[5m\e[38;5;226mTAN\e[0m\e[0m' ]]
}

@test "renders nothing when the session has no tangent" {
  run_segment main-1
  [[ "$status" -eq 0 ]]
  [[ "$output" == "" ]]
}

@test "renders nothing without a session id" {
  make_tangent main-1 first open
  run_segment ""
  [[ "$status" -eq 0 ]]
  [[ "$output" == "" ]]
}

@test "ignores the tangents of another session" {
  make_tangent main-2 first open
  make_tangent main-1 second open

  run_segment main-1
  [[ "$output" == $'\e[5m\e[38;5;226mTAN\e[0m\e[0m' ]]
}

@test "renders a closed tangent with the same icon color as an open one" {
  make_tangent main-1 first closed

  run_segment main-1
  [[ "$output" == $'\e[38;5;226mTAN\e[0m' ]]
}

@test "blinks the open tangent and not the closed one" {
  make_tangent main-1 first open
  make_tangent main-1 second closed

  run_segment main-1
  [[ "$output" == $'\e[5m\e[38;5;226mTAN\e[0m\e[0m\e[38;5;226mTAN\e[0m' ]]
}

@test "renders an acknowledged tangent not at all" {
  make_tangent main-1 first acknowledged
  make_tangent main-1 second open

  run_segment main-1
  [[ "$output" == $'\e[5m\e[38;5;226mTAN\e[0m\e[0m' ]]
}

@test "ignores a tangent folder without status.txt" {
  mkdir -p "$STATE_DIR/main-1/first"

  run_segment main-1
  [[ "$output" == "" ]]
}
