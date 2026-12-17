bats_load_library 'helper'

setup() {
  bats_tmp_dir
  sourcePrefix="source '${OROSHI_ROOT}/tools/term/zsh/config/functions/autoload/ai/real-web/__lib/realWebRestartDaemon.zsh'"

  export CALLS="$BATS_TMP_DIR/calls"
  dev-browser() { print -r -- "DISPLAY=$DISPLAY $*" >>"$CALLS"; }
  bats_mock dev-browser
}

@test "stops the daemon, then starts it on the given display" {
  bats_run_zsh "${sourcePrefix}; realWebRestartDaemon :42"
  [[ "$status" -eq 0 ]]
  [[ "$(head -n 1 "$CALLS")" == *" stop" ]]
  [[ "$(tail -n 1 "$CALLS")" == "DISPLAY=:42 "* ]]
  [[ "$(wc -l <"$CALLS")" -eq 2 ]]
}

@test "starts the daemon even when stopping it fails" {
  dev-browser() {
    print -r -- "DISPLAY=$DISPLAY $*" >>"$CALLS"
    [[ "$1" == "stop" ]] && return 1
    return 0
  }
  bats_mock dev-browser

  bats_run_zsh "${sourcePrefix}; realWebRestartDaemon :42"
  [[ "$status" -eq 0 ]]
  [[ "$(tail -n 1 "$CALLS")" == "DISPLAY=:42 "* ]]
}

@test "never starts the daemon headless" {
  bats_run_zsh "${sourcePrefix}; realWebRestartDaemon :42"
  [[ "$(cat "$CALLS")" != *"--headless"* ]]
}

@test "fails without a display" {
  bats_run_zsh "${sourcePrefix}; realWebRestartDaemon"
  [[ "$status" -ne 0 ]]
  [[ ! -f "$CALLS" ]]
}
