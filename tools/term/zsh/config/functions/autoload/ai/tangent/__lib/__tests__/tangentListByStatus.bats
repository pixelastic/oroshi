bats_load_library 'helper'

setup() {
  bats_tmp_dir
  bats_mock_env OROSHI_FOLDER_STATE "$BATS_TMP_DIR/state"
  sourcePrefix="source '${OROSHI_ROOT}/tools/term/zsh/config/functions/autoload/ai/tangent/__lib/tangentListByStatus.zsh'"
  STATE_DIR="$BATS_TMP_DIR/state/tangent"
}

# Create a tangent folder with the given status: <main> <slug> <status>
make_tangent() {
  mkdir -p "$STATE_DIR/$1/$2"
  echo "$3" >"$STATE_DIR/$1/$2/status.txt"
}

@test "prints the folders of a session that have the status, one per line" {
  make_tangent main-1 first closed
  make_tangent main-1 second open
  make_tangent main-1 third closed

  bats_run_zsh "${sourcePrefix}; tangentListByStatus main-1 closed"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "$STATE_DIR/main-1/first"$'\n'"$STATE_DIR/main-1/third" ]]
}

@test "ignores the folders of another session" {
  make_tangent main-1 first closed
  make_tangent main-2 second closed

  bats_run_zsh "${sourcePrefix}; tangentListByStatus main-1 closed"
  [[ "$output" == "$STATE_DIR/main-1/first" ]]
}

@test "prints nothing when no folder has the status" {
  make_tangent main-1 first open

  bats_run_zsh "${sourcePrefix}; tangentListByStatus main-1 closed"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "" ]]
}

@test "prints nothing for an unknown session" {
  bats_run_zsh "${sourcePrefix}; tangentListByStatus main-9 closed"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "" ]]
}

@test "prints nothing without a session id" {
  make_tangent main-1 first closed

  bats_run_zsh "${sourcePrefix}; tangentListByStatus '' closed"
  [[ "$output" == "" ]]
}
