bats_load_library 'helper'

# The many-connections test fills the container's sessions, so the tests of this file run in order
export BATS_NO_PARALLELIZE_WITHIN_FILE=true

# Start the Docker SSH container once for all tests (idempotent)
setup_file() {
  bats_ssh_mock_start
}

setup() {
  bats_tmp_dir
}

@test "the shared bats folder belongs to the current user" {
  [[ "$(stat --format %U "$OROSHI_FOLDER_CACHE/bats")" = "$(id --user --name)" ]]
}

@test "scp writes a file that is visible on the host at the same path" {
  echo "hello from local" > "$BATS_TMP_DIR/input.txt"
  # scp runs /usr/bin/ssh by default, which the sandbox refuses. -S picks the ssh
  # of PATH, which the sandbox mediates
  run scp -S ssh "$BATS_TMP_DIR/input.txt" "mock:$BATS_TMP_DIR/output.txt"
  [[ "$status" -eq 0 ]]
  [[ -f "$BATS_TMP_DIR/output.txt" ]]
  [[ "$(cat "$BATS_TMP_DIR/output.txt")" = "hello from local" ]]
}

@test "ssh executes a command on the mock host and returns its output" {
  run ssh mock "echo hello"
  [[ "$status" -eq 0 ]]
  [[ "$output" = "hello" ]]
}

@test "ssh accepts many connections opened at the same time" {
  # Many concurrent sessions: multiplexed over the ControlMaster connection,
  # bounded by the container's MaxSessions
  local pids=()
  for i in {1..30}; do
    ssh mock "true" &
    pids+=($!)
  done

  local failures=0
  for pid in "${pids[@]}"; do
    wait "$pid" || failures=$((failures + 1))
  done
  [[ "$failures" -eq 0 ]]
}
