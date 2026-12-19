bats_load_library 'helper'

setup() {
  bats_tmp_dir
  bats_disable_worktree_aware

  export REAL_WEB_CHROME_PORT=39299
  export CALLS="$BATS_TMP_DIR/calls"

  # Chrome runs as a process that the search finds by its class
  pgrep() {
    print -r -- "pgrep $*" >>"$CALLS"
    [[ -n "$CHROME_PID" ]] && echo "$CHROME_PID"
  }
  bats_mock pgrep
}

teardown() {
  [[ -n "$CHROME_PID" ]] && kill "$CHROME_PID" 2>/dev/null
  return 0
}

@test "succeeds when no Chrome runs" {
  bats_run_zsh "real-web-chrome-stop"
  [[ "$status" -eq 0 ]]
}

@test "stops the Chrome of the class oroshi-real-web" {
  export CHROME_PID="$(setsid sleep 30 >/dev/null 2>&1 </dev/null & echo $!)"
  bats_run_zsh "real-web-chrome-stop"
  [[ "$status" -eq 0 ]]
  [[ ! -d "/proc/$CHROME_PID" ]]
  [[ "$(cat "$CALLS")" == *"--class=oroshi-real-web"* ]]
}
