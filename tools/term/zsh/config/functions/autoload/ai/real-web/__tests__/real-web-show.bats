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

  # dev-browser reads its script on stdin. The mock tells the scripts apart by content:
  # - console.log: reads the current URL, which it takes from $URL_FILE
  # - goto: reopens a URL, which it stores in $URL_FILE
  # - anything else: starts the daemon, where it records whether the profile lock was still there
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
    local lock="absent"
    [[ -f "$LOCK_FILE" ]] && lock="present"
    print -r -- "dev-browser DISPLAY=$DISPLAY start lock=$lock" >>"$CALLS"
  }
  bats_mock dev-browser

  # A Chrome runs on the profile, and a page is open on it
  touch "$LOCK_FILE"
  echo "https://www.decathlon.fr/cart" >"$URL_FILE"
}

@test "carries the current URL to the real display" {
  bats_run_zsh "DISPLAY=:0 real-web-show"
  [[ "$status" -eq 0 ]]
  [[ "$(cat "$URL_FILE")" == "https://www.decathlon.fr/cart" ]]
  [[ "$(cat "$CALLS")" == *"dev-browser DISPLAY=:0 goto"* ]]
}

@test "prints the URL it carried over" {
  bats_run_zsh "DISPLAY=:0 real-web-show"
  [[ "$output" == "https://www.decathlon.fr/cart" ]]
}

@test "closes Chrome and waits for the profile to be free before it restarts" {
  bats_run_zsh "DISPLAY=:0 real-web-show"
  [[ "$status" -eq 0 ]]
  [[ "$(sed --quiet '1p' "$CALLS")" == "dev-browser stop" ]]
  [[ "$(cat "$CALLS")" == *"start lock=absent"* ]]
}

@test "restarts the daemon with the real DISPLAY" {
  bats_run_zsh "DISPLAY=:0 real-web-show"
  [[ "$(cat "$CALLS")" == *"dev-browser DISPLAY=:0 start"* ]]
}

@test "reopens the URL after the restart" {
  bats_run_zsh "DISPLAY=:0 real-web-show"
  [[ "$(tail --lines 1 "$CALLS")" == *"goto" ]]
}

@test "fails with a clear message when no page is open" {
  rm "$URL_FILE"
  bats_run_zsh "DISPLAY=:0 real-web-show"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"no page is open"* ]]
  [[ "$(cat "$CALLS" 2>/dev/null)" != *"stop"* ]]
}

@test "fails with a clear message when the real display is unknown" {
  bats_run_zsh "unset DISPLAY; real-web-show"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"DISPLAY"* ]]
  [[ ! -f "$CALLS" ]]
}

@test "fails with a clear message when the profile stays locked" {
  dev-browser() {
    [[ "$1" == "stop" ]] && return 0
    [[ "$(cat)" == *console.log* ]] && cat "$URL_FILE"
    return 0
  }
  bats_mock dev-browser
  bats_run_zsh "REAL_WEB_PROFILE_ATTEMPTS=3 DISPLAY=:0 real-web-show"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"profile is still locked"* ]]
}
