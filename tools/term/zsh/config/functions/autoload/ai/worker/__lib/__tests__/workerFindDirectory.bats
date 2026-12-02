bats_load_library 'helper'

setup() {
  bats_tmp_dir
  bats_mock_env OROSHI_FOLDER_STATE "$BATS_TMP_DIR/state"
  sourcePrefix="source '${OROSHI_ROOT}/tools/term/zsh/config/functions/autoload/ai/worker/__lib/workerFindDirectory.zsh'"
  STATE_DIR="$BATS_TMP_DIR/state/worker"
}

# Create a worker folder with the session marker of the given id: <main> <slug> <worker-session>
make_worker() {
  mkdir -p "$STATE_DIR/$1/$2"
  touch "$STATE_DIR/$1/$2/session-$3"
}

@test "prints the folder whose session marker matches the session id" {
  make_worker main-1 first worker-a
  make_worker main-1 second worker-b

  bats_run_zsh "${sourcePrefix}; workerFindDirectory worker-b"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "$STATE_DIR/main-1/second" ]]
}

@test "finds the folder under any main session" {
  make_worker main-1 first worker-a
  make_worker main-2 second worker-b

  bats_run_zsh "${sourcePrefix}; workerFindDirectory worker-b"
  [[ "$output" == "$STATE_DIR/main-2/second" ]]
}

@test "fails when no folder matches" {
  make_worker main-1 first worker-a

  bats_run_zsh "${sourcePrefix}; workerFindDirectory worker-z"
  [[ "$status" -ne 0 ]]
  [[ "$output" == "" ]]
}

@test "fails without a session id" {
  make_worker main-1 first worker-a

  bats_run_zsh "${sourcePrefix}; workerFindDirectory ''"
  [[ "$status" -ne 0 ]]
}

@test "ignores a folder without a session marker" {
  mkdir -p "$STATE_DIR/main-1/first"

  bats_run_zsh "${sourcePrefix}; workerFindDirectory worker-a"
  [[ "$status" -ne 0 ]]
}
