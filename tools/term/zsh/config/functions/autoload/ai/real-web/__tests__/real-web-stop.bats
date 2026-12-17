bats_load_library 'helper'

setup() {
  bats_tmp_dir
  bats_mock_env OROSHI_FOLDER_STATE "$BATS_TMP_DIR/state"
  bats_disable_worktree_aware

  export CALLS="$BATS_TMP_DIR/calls"
  export PID_FILE="$BATS_TMP_DIR/state/real-web/xvfb.pid"

  Xvfb() { :; }
  dev-browser() { print -r -- "dev-browser $*" >>"$CALLS"; }
  process-name() { echo Xvfb; }
  bats_mock Xvfb dev-browser process-name

  # Removes a real command from the zsh command table. The table fills on first read, so read it before the removal.
  hideCommand='hideCommand() { : $commands[$1]; unset "commands[$1]"; }; hideCommand'
}

teardown() {
  [[ -n "$SCREEN_PID" ]] && kill "$SCREEN_PID" 2>/dev/null
  return 0
}

# A virtual screen runs, and its process ID is recorded
startScreen() {
  SCREEN_PID="$(setsid sleep 30 >/dev/null 2>&1 & echo $!)"
  mkdir -p "$(dirname "$PID_FILE")"
  echo "$SCREEN_PID" >"$PID_FILE"
}

@test "stops the daemon and Xvfb" {
  startScreen

  bats_run_zsh "real-web-stop"
  [[ "$status" -eq 0 ]]
  [[ "$(cat "$CALLS")" == "dev-browser stop" ]]
  [[ ! -d "/proc/$SCREEN_PID" ]]
  [[ ! -f "$PID_FILE" ]]
}

@test "succeeds when nothing runs" {
  dev-browser() { return 1; }
  bats_mock dev-browser

  bats_run_zsh "real-web-stop"
  [[ "$status" -eq 0 ]]
}

@test "leaves a process alone when the recorded ID is no longer Xvfb" {
  startScreen
  process-name() { echo firefox; }
  bats_mock process-name

  bats_run_zsh "real-web-stop"
  [[ "$status" -eq 0 ]]
  [[ -d "/proc/$SCREEN_PID" ]]
  [[ ! -f "$PID_FILE" ]]
}

@test "fails with a clear message when Xvfb is missing" {
  bats_unmock Xvfb
  bats_run_zsh "${hideCommand} Xvfb; real-web-stop"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"Xvfb is not installed"* ]]
}

@test "fails with a clear message when dev-browser is missing" {
  bats_unmock dev-browser
  bats_run_zsh "${hideCommand} dev-browser; real-web-stop"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"dev-browser is not installed"* ]]
}
