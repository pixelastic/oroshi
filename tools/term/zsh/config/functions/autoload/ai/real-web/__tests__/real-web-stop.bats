bats_load_library 'helper'

setup() {
  bats_tmp_dir
  bats_disable_worktree_aware

  export REAL_WEB_CHROME_PORT=39299
  export PROCESSES="$BATS_TMP_DIR/processes"
  touch "$PROCESSES"

  # Fake process table, one "<pid> <command line>" per line. The mock searches it like pgrep.
  pgrep() {
    grep --extended-regexp -- "${@: -1}" "$PROCESSES" |
      head --lines 1 |
      cut --delimiter ' ' --fields 1
  }
  bats_mock pgrep
}

teardown() {
  local pid _
  while read -r pid _; do
    kill "$pid" 2>/dev/null
  done <"$PROCESSES"
  return 0
}

# Start a sleeping process, and list it as the Chrome of a port
fake_chrome() {
  local pid="$(setsid sleep 30 >/dev/null 2>&1 </dev/null & echo $!)"
  echo "$pid chrome --remote-debugging-port=$1 --ozone-platform=x11 --class=oroshi-real-web" >>"$PROCESSES"
  echo "$pid"
}

@test "succeeds when no Chrome runs" {
  bats_run_zsh "real-web-stop"
  [[ "$status" -eq 0 ]]
}

@test "stops the Chrome of the default port" {
  local pid="$(fake_chrome 39299)"
  bats_run_zsh "real-web-stop"
  [[ "$status" -eq 0 ]]
  [[ ! -d "/proc/$pid" ]]
}

@test "leaves the Chrome of another port running" {
  local otherPid="$(fake_chrome 39298)"
  local pid="$(fake_chrome 39297)"
  bats_run_zsh "real-web-stop --port 39297"
  [[ "$status" -eq 0 ]]
  [[ ! -d "/proc/$pid" ]]
  [[ -d "/proc/$otherPid" ]]
}

@test "leaves a Chrome whose port only starts with the same digits" {
  local pid="$(fake_chrome 39297)"
  bats_run_zsh "real-web-stop --port 3929"
  [[ "$status" -eq 0 ]]
  [[ -d "/proc/$pid" ]]
}
