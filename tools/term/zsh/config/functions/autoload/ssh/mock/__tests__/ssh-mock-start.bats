bats_load_library 'helper'

setup() {
  bats_tmp_dir
  bats_mock_env OROSHI_FOLDER_CACHE "$BATS_TMP_DIR"

  # No container runs
  docker-container-is-running() { return 1; }

  # Log each docker call. The check is the "run --rm" call: it records the probe
  # it receives, then succeeds or fails as CHECK_STATUS says
  docker() {
    echo "$*" >>"$BATS_TMP_DIR/docker.log"
    [[ "$1 $2" == "run --rm" ]] || return 0

    # The probe is the last argument. The mock runs in zsh, so this loop finds it
    local probeFile
    for probeFile in "$@"; do :; done
    stat --format %a "$probeFile" >"$BATS_TMP_DIR/probe.mode"
    return "${CHECK_STATUS:-0}"
  }

  bats_mock docker-container-is-running docker
}

@test "starts the mock when the folder is mapped" {
  bats_run_zsh "ssh-mock-start"

  [[ "$status" -eq 0 ]]
  local runCalls="$(grep '^run ' "$BATS_TMP_DIR/docker.log")"
  [[ "$runCalls" == "run --rm "*$'\n'"run --detach "* ]]
}

@test "checks the folder read-only, as a user who does not own it" {
  bats_run_zsh "ssh-mock-start"

  local checkCall="$(grep '^run --rm ' "$BATS_TMP_DIR/docker.log")"
  [[ "$checkCall" == *"--user 999 "* ]]
  [[ "$checkCall" == *"--volume $BATS_TMP_DIR/bats:$BATS_TMP_DIR/bats:ro "* ]]
  [[ "$checkCall" == *"ssh-mock test -O $BATS_TMP_DIR/bats/"* ]]
}

@test "fails and starts nothing when the check fails" {
  bats_mock_env CHECK_STATUS 1

  bats_run_zsh "ssh-mock-start"

  [[ "$status" -eq 1 ]]
  [[ "$output" == *"$BATS_TMP_DIR/bats is not mapped"* ]]
  [[ "$(grep --count '^run --detach ' "$BATS_TMP_DIR/docker.log")" -eq 0 ]]
}

@test "leaves no probe file behind after a successful check" {
  bats_run_zsh "ssh-mock-start"

  [[ "$(cat "$BATS_TMP_DIR/probe.mode")" == "600" ]]
  [[ "$(ls --almost-all "$BATS_TMP_DIR/bats")" == "" ]]
}

@test "leaves no probe file behind after a failed check" {
  bats_mock_env CHECK_STATUS 1

  bats_run_zsh "ssh-mock-start"

  [[ "$(cat "$BATS_TMP_DIR/probe.mode")" == "600" ]]
  [[ "$(ls --almost-all "$BATS_TMP_DIR/bats")" == "" ]]
}

@test "fails without a check when the probe file cannot be created" {
  mktemp() { return 1; }
  bats_mock mktemp

  bats_run_zsh "ssh-mock-start"

  [[ "$status" -eq 1 ]]
  [[ "$output" != *"is not mapped"* ]]
  [[ "$(grep --count '^run ' "$BATS_TMP_DIR/docker.log")" -eq 0 ]]
}
