bats_load_library 'helper'

setup() {
  bats_tmp_dir
  bats_mock_env OROSHI_FOLDER_STATE "$BATS_TMP_DIR/state"
  sourcePrefix="source '${OROSHI_ROOT}/tools/term/zsh/config/functions/autoload/ai/worker/__lib/workerListByStatus.zsh'"
  STATE_DIR="$BATS_TMP_DIR/state/worker"
}

# Create a worker folder with the given status: <main> <slug> <status>
make_worker() {
  mkdir -p "$STATE_DIR/$1/$2"
  echo "$3" >"$STATE_DIR/$1/$2/status.txt"
}

@test "prints the folders of a session that have the status, one per line" {
  make_worker main-1 first closed
  make_worker main-1 second open
  make_worker main-1 third closed

  bats_run_zsh "${sourcePrefix}; workerListByStatus main-1 closed"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "$STATE_DIR/main-1/first"$'\n'"$STATE_DIR/main-1/third" ]]
}

@test "ignores the folders of another session" {
  make_worker main-1 first closed
  make_worker main-2 second closed

  bats_run_zsh "${sourcePrefix}; workerListByStatus main-1 closed"
  [[ "$output" == "$STATE_DIR/main-1/first" ]]
}

@test "prints nothing when no folder has the status" {
  make_worker main-1 first open

  bats_run_zsh "${sourcePrefix}; workerListByStatus main-1 closed"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "" ]]
}

@test "prints nothing for an unknown session" {
  bats_run_zsh "${sourcePrefix}; workerListByStatus main-9 closed"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "" ]]
}

@test "prints nothing without a session id" {
  make_worker main-1 first closed

  bats_run_zsh "${sourcePrefix}; workerListByStatus '' closed"
  [[ "$output" == "" ]]
}
