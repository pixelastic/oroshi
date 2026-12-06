bats_load_library 'helper'

setup() {
  bats_tmp_dir
  bats_mock_env OROSHI_FOLDER_STATE "$BATS_TMP_DIR/state"
  bats_disable_worktree_aware

  SEGMENT="${OROSHI_ROOT}/tools/ai/claude/config/statusline/segments/worker.zsh"
  STATE_DIR="$BATS_TMP_DIR/state/worker"

  colors-load-definitions() {
    typeset -gA COLORS
    COLORS[text]=15
    COLORS[claude-spinoff-worker-icon]=46
  }
  icons-load-definitions() {
    typeset -gA ICONS
    ICONS[claude-spinoff-worker]="WRK"
  }
  bats_mock colors-load-definitions icons-load-definitions
}

# Create a worker folder with the given status: <session> <slug> <status>
make_worker() {
  mkdir -p "$STATE_DIR/$1/$2"
  echo "$3" >"$STATE_DIR/$1/$2/status.txt"
}

# Run the segment for the given session and print REPLY
run_segment() {
  bats_run_zsh "colors-load-definitions; icons-load-definitions; source '$SEGMENT'; getWorkerSegment $1; print -rn -- \$REPLY"
}

@test "renders one icon per open worker and one per closed worker" {
  make_worker main-1 first open
  make_worker main-1 second open
  make_worker main-1 third closed

  run_segment main-1
  [[ "$status" -eq 0 ]]
  [[ "$output" == $'\e[5m\e[38;5;46mWRK\e[0m\e[0m\e[5m\e[38;5;46mWRK\e[0m\e[0m\e[38;5;46mWRK\e[0m' ]]
}

@test "renders an acknowledged worker not at all" {
  make_worker main-1 first acknowledged
  make_worker main-1 second open

  run_segment main-1
  [[ "$output" == $'\e[5m\e[38;5;46mWRK\e[0m\e[0m' ]]
}

@test "renders nothing when the session has no worker" {
  run_segment main-1
  [[ "$status" -eq 0 ]]
  [[ "$output" == "" ]]
}

@test "renders nothing without a session id" {
  make_worker main-1 first open
  run_segment ""
  [[ "$status" -eq 0 ]]
  [[ "$output" == "" ]]
}

@test "ignores the workers of another session" {
  make_worker main-2 first open
  make_worker main-1 second open

  run_segment main-1
  [[ "$output" == $'\e[5m\e[38;5;46mWRK\e[0m\e[0m' ]]
}

@test "colors the icon with the worker icon color" {
  colors-load-definitions() {
    typeset -gA COLORS
    COLORS[text]=15
    COLORS[claude-spinoff-worker-icon]=99
  }
  bats_mock colors-load-definitions
  make_worker main-1 first closed

  run_segment main-1
  [[ "$output" == $'\e[38;5;99mWRK\e[0m' ]]
}

@test "ignores a worker folder without status.txt" {
  mkdir -p "$STATE_DIR/main-1/first"

  run_segment main-1
  [[ "$output" == "" ]]
}
