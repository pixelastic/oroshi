bats_load_library 'helper'

setup() {
  bats_tmp_dir
  bats_mock_env OROSHI_FOLDER_STATE "$BATS_TMP_DIR/state"
  bats_disable_worktree_aware

  export CALLS="$BATS_TMP_DIR/calls"
  export URL_FILE="$BATS_TMP_DIR/url"
  export LOCK_FILE="$BATS_TMP_DIR/profile/default/SingletonLock"
  export REAL_WEB_PROFILE_ROOT="$BATS_TMP_DIR/profile"
  export PID_FILE="$BATS_TMP_DIR/state/real-web/xvfb.pid"
  mkdir --parents "$(dirname "$LOCK_FILE")"

  # Xvfb takes the display it is given, reports its number on file descriptor 3, then stays up.
  export REAL_WEB_DISPLAY=":102"
  Xvfb() {
    print -r -- "Xvfb $*" >>"$CALLS"
    print -r -- "${1#:}" >&3
    exec sleep 30
  }
  process-name() { echo Xvfb; }

  # dev-browser reads its script on stdin. The mock tells the scripts apart by content:
  # - console.log: reads the current URL, which it takes from $URL_FILE
  # - goto: reopens a URL, which it stores in $URL_FILE
  # - anything else: starts the daemon
  # Stopping removes the profile lock after a short delay, like Chrome flushing its profile.
  dev-browser() {
    if [[ "$1" == "stop" ]]; then
      print -r -- "dev-browser stop" >>"$CALLS"
      (sleep 0.3; rm --force "$LOCK_FILE") >/dev/null 2>&1 &
      return 0
    fi
    local script="$(cat)"
    if [[ "$script" == *console.log* ]]; then
      [[ -f "$URL_FILE" ]] && cat "$URL_FILE"
      return 0
    fi
    if [[ "$script" == *goto* ]]; then
      print -r -- "dev-browser DISPLAY=$DISPLAY goto" >>"$CALLS"
      print -r -- "$script" | grep --only-matching --extended-regexp 'https?://[^"]+' >"$URL_FILE"
      return 0
    fi
    print -r -- "dev-browser DISPLAY=$DISPLAY start" >>"$CALLS"
  }
  bats_mock Xvfb process-name dev-browser

  # A Chrome runs on the profile, and a page is open on it
  touch "$LOCK_FILE"
  echo "https://www.decathlon.fr/cart" >"$URL_FILE"
}

teardown() {
  [[ -f "$PID_FILE" ]] && kill "$(cat "$PID_FILE")" 2>/dev/null
  return 0
}

@test "carries the current URL back to the virtual display" {
  bats_run_zsh "DISPLAY=:0 real-web-hide"
  [[ "$status" -eq 0 ]]
  [[ "$(cat "$URL_FILE")" == "https://www.decathlon.fr/cart" ]]
  [[ "$(tail --lines 2 "$CALLS" | head --lines 1)" == *"DISPLAY=127.0.0.1:102 start" ]]
  [[ "$(tail --lines 1 "$CALLS")" == *"goto" ]]
}

@test "prints the URL it carried over" {
  bats_run_zsh "DISPLAY=:0 real-web-hide"
  [[ "$output" == "https://www.decathlon.fr/cart" ]]
}

@test "starts the virtual screen when none runs" {
  bats_run_zsh "DISPLAY=:0 real-web-hide"
  [[ "$status" -eq 0 ]]
  [[ "$(cat "$CALLS")" == *"Xvfb :102 -displayfd 3"* ]]
}

@test "reuses the virtual screen that runs" {
  bats_run_zsh "real-web-start"
  : >|"$CALLS"
  touch "$LOCK_FILE"

  bats_run_zsh "DISPLAY=:0 real-web-hide"
  [[ "$status" -eq 0 ]]
  [[ "$(cat "$CALLS")" != *"Xvfb"* ]]
  [[ "$(cat "$CALLS")" == *"dev-browser DISPLAY=127.0.0.1:102 start"* ]]
}

@test "closes Chrome before it restarts the daemon" {
  bats_run_zsh "DISPLAY=:0 real-web-hide"
  [[ "$(sed --quiet '/dev-browser/{p;q}' "$CALLS")" == "dev-browser stop" ]]
}

@test "restarts the daemon with the virtual DISPLAY" {
  bats_run_zsh "DISPLAY=:0 real-web-hide"
  [[ "$(cat "$CALLS")" == *"dev-browser DISPLAY=127.0.0.1:102 start"* ]]
  [[ "$(cat "$CALLS")" != *"DISPLAY=:0 start"* ]]
}

@test "fails with a clear message when no page is open" {
  rm "$URL_FILE"
  bats_run_zsh "DISPLAY=:0 real-web-hide"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"no page is open"* ]]
  [[ "$(cat "$CALLS" 2>/dev/null)" != *"Xvfb"* ]]
}

@test "show then hide returns to the virtual screen on the same URL" {
  bats_run_zsh "real-web-start"
  touch "$LOCK_FILE"
  : >|"$CALLS"

  bats_run_zsh "DISPLAY=:0 real-web-show; touch '$LOCK_FILE'; DISPLAY=:0 real-web-hide"
  [[ "$status" -eq 0 ]]
  [[ "$(cat "$URL_FILE")" == "https://www.decathlon.fr/cart" ]]
  [[ "$(grep --count 'start' "$CALLS")" -eq 2 ]]
  [[ "$(grep 'start' "$CALLS" | head --lines 1)" == *"DISPLAY=:0 "* ]]
  [[ "$(grep 'start' "$CALLS" | tail --lines 1)" == *"DISPLAY=127.0.0.1:102 "* ]]
}
