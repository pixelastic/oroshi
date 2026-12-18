bats_load_library 'helper'

setup() {
  bats_tmp_dir
  bats_mock_env OROSHI_FOLDER_STATE "$BATS_TMP_DIR/state"
  bats_disable_worktree_aware

  export CALLS="$BATS_TMP_DIR/calls"
  export PID_FILE="$BATS_TMP_DIR/state/real-web/xvfb.pid"

  # Xvfb takes display :99, reports it on file descriptor 3, then stays up. dev-browser logs its calls and the DISPLAY it sees.
  Xvfb() {
    print -r -- "Xvfb $*" >>"$CALLS"
    print 99 >&3
    exec sleep 30
  }
  dev-browser() { print -r -- "dev-browser DISPLAY=$DISPLAY $*" >>"$CALLS"; }
  process-name() { echo Xvfb; }
  bats_mock Xvfb dev-browser process-name

  # Removes a real command from the zsh command table. The table fills on first read, so read it before the removal.
  hideCommand='hideCommand() { : $commands[$1]; unset "commands[$1]"; }; hideCommand'
}

teardown() {
  [[ -f "$PID_FILE" ]] && kill "$(cat "$PID_FILE")" 2>/dev/null
  return 0
}

@test "starts Xvfb on a free display and passes it to the daemon" {
  bats_run_zsh "real-web-start"
  [[ "$status" -eq 0 ]]
  [[ "$(cat "$CALLS")" == *"Xvfb -displayfd 3"* ]]
  [[ "$(cat "$CALLS")" == *"dev-browser DISPLAY=:99 "* ]]
}

@test "starts the daemon headed, never headless" {
  bats_run_zsh "real-web-start"
  [[ "$status" -eq 0 ]]
  [[ "$(cat "$CALLS")" == *"dev-browser DISPLAY=:99"* ]]
  [[ "$(cat "$CALLS")" != *"--headless"* ]]
}

@test "restarts a daemon that already runs on another display" {
  # A daemon runs on :5. Stopping it clears its display, starting it records the DISPLAY it got.
  export DAEMON_FILE="$BATS_TMP_DIR/daemon-display"
  echo ":5" >"$DAEMON_FILE"
  dev-browser() {
    print -r -- "dev-browser DISPLAY=$DISPLAY $*" >>"$CALLS"
    [[ "$1" == "stop" ]] && rm --force "$DAEMON_FILE" && return 0
    [[ -f "$DAEMON_FILE" ]] && return 1
    echo "$DISPLAY" >"$DAEMON_FILE"
  }
  bats_mock dev-browser

  bats_run_zsh "real-web-start"
  [[ "$status" -eq 0 ]]
  [[ "$(cat "$DAEMON_FILE")" == ":99" ]]
}

@test "prints the display it used" {
  bats_run_zsh "real-web-start"
  [[ "$output" == ":99" ]]
}

@test "replaces the virtual screen of a previous start" {
  local previous="$(setsid sleep 30 >/dev/null 2>&1 & echo $!)"
  mkdir -p "$(dirname "$PID_FILE")"
  echo "$previous" >"$PID_FILE"

  bats_run_zsh "real-web-start"
  [[ "$status" -eq 0 ]]
  [[ ! -d "/proc/$previous" ]]
}

@test "fails with a clear message when Xvfb is missing" {
  bats_unmock Xvfb
  bats_run_zsh "${hideCommand} Xvfb; real-web-start"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"Xvfb is not installed"* ]]
  [[ ! -f "$CALLS" ]]
}

@test "fails with a clear message when dev-browser is missing" {
  bats_unmock dev-browser
  bats_run_zsh "${hideCommand} dev-browser; real-web-start"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"dev-browser is not installed"* ]]
  [[ ! -f "$CALLS" ]]
}

@test "starts the daemon with a temp folder inside the dev-browser folder" {
  # Chrome binds its singleton socket in its temp folder, so a sandbox can only grant a folder it knows
  export REAL_WEB_PROFILE_ROOT="$BATS_TMP_DIR/dev-browser"
  dev-browser() { print -r -- "dev-browser TMPDIR=$TMPDIR $*" >>"$CALLS"; }
  bats_mock dev-browser

  bats_run_zsh "real-web-start"
  [[ "$status" -eq 0 ]]
  [[ "$(cat "$CALLS")" == *"dev-browser TMPDIR=$BATS_TMP_DIR/dev-browser/v1/tmp "* ]]
  [[ -d "$BATS_TMP_DIR/dev-browser/v1/tmp" ]]
}
