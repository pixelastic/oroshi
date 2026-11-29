bats_load_library 'helper'

setup() {
  bats_tmp_dir
  sourcePrefix="source '${OROSHI_ROOT}/tools/term/zsh/config/functions/autoload/download/__lib/launcher.zsh'"
  mkdir -p "$BATS_TMP_DIR/folder" "$BATS_TMP_DIR/folder2" "$BATS_TMP_DIR/work"
}

@test "starts the command with nohup setsid sh" {
  bats_run_zsh "$sourcePrefix && dl-launch-command '$BATS_TMP_DIR/folder' '$BATS_TMP_DIR/work' 'true'"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "nohup setsid sh -c "* ]]
}

@test "builds a command with no zsh syntax" {
  bats_run_zsh "$sourcePrefix && dl-launch-command '$BATS_TMP_DIR/folder' '$BATS_TMP_DIR/work' \"wget --continue 'https://example.com/file.bin'\""
  [[ "$status" -eq 0 ]]
  [[ "$output" != *"[["* ]]
  [[ "$output" != *'$'\''*' ]]
  [[ "$output" != *'${('* ]]

  # A POSIX shell parses it without running it
  printf '%s\n' "$output" >"$BATS_TMP_DIR/command.sh"
  run dash -n "$BATS_TMP_DIR/command.sh"
  [[ "$status" -eq 0 ]]
}

@test "prints the pid, and runs the command in the destination" {
  bats_run_zsh "$sourcePrefix && dl-launch-detached '$BATS_TMP_DIR/folder' '$BATS_TMP_DIR/work' 'pwd'"
  [[ "$status" -eq 0 ]]
  [[ "$output" =~ ^[0-9]+$ ]]

  bats_wait_for_file "$BATS_TMP_DIR/folder/exit-code.txt"
  [[ "$(cat "$BATS_TMP_DIR/folder/output.log")" == "$BATS_TMP_DIR/work" ]]
}

@test "writes the exit code of the command" {
  bats_run_zsh "$sourcePrefix && dl-launch-detached '$BATS_TMP_DIR/folder' '$BATS_TMP_DIR/work' 'exit 7'"
  bats_wait_for_file "$BATS_TMP_DIR/folder/exit-code.txt"
  sleep 0.2
  [[ "$(cat "$BATS_TMP_DIR/folder/exit-code.txt")" == "7" ]]
}

@test "runs several commands in order, in one process" {
  bats_run_zsh "$sourcePrefix && dl-launch-detached \
    '$BATS_TMP_DIR/folder' '$BATS_TMP_DIR/work' 'echo first >>$BATS_TMP_DIR/order' \
    '$BATS_TMP_DIR/folder2' '$BATS_TMP_DIR/work' 'echo second >>$BATS_TMP_DIR/order'"
  bats_wait_for_file "$BATS_TMP_DIR/folder2/exit-code.txt"
  sleep 0.2
  [[ "$(cat "$BATS_TMP_DIR/order")" == "first
second" ]]
  [[ -f "$BATS_TMP_DIR/folder/exit-code.txt" ]]
}

@test "reports alive a pid whose command line contains the URL" {
  sh -c 'sleep 5 # https://example.com/file.bin' &
  local pid=$!

  bats_run_zsh "$sourcePrefix && dl-launch-is-alive $pid 'https://example.com/file.bin'"
  kill "$pid"
  [[ "$status" -eq 0 ]]
}

@test "does not report alive a pid whose command line lacks the URL" {
  sh -c 'sleep 5 # https://example.com/other.bin' &
  local pid=$!

  bats_run_zsh "$sourcePrefix && dl-launch-is-alive $pid 'https://example.com/file.bin'"
  kill "$pid"
  [[ "$status" -ne 0 ]]
}

@test "does not report alive a pid that does not exist" {
  bats_run_zsh "$sourcePrefix && dl-launch-is-alive 99999999 'https://example.com/file.bin'"
  [[ "$status" -ne 0 ]]
}

@test "reports alive a launched command whose URL holds an apostrophe" {
  local url="https://example.com/Dawson's%20Creek.mkv"
  bats_run_zsh "$sourcePrefix && url=\"$url\" && dl-launch-detached '$BATS_TMP_DIR/folder' '$BATS_TMP_DIR/work' \"sleep 5; : \${(qq)url}\""
  local pid="$output"

  bats_run_zsh "$sourcePrefix && dl-launch-is-alive $pid \"$url\""
  local isAliveStatus="$status"
  kill -- "-$pid"
  [[ "$isAliveStatus" -eq 0 ]]
}

@test "kills a launched command whose URL holds an apostrophe, through the remote script" {
  local url="https://example.com/Dawson's%20Creek.mkv"
  bats_run_zsh "source '${OROSHI_ROOT}/tools/term/zsh/config/functions/autoload/download/__lib/killer.zsh' && url=\"$url\" && dl-launch-detached '$BATS_TMP_DIR/folder' '$BATS_TMP_DIR/work' \"sleep 5; : \${(qq)url}\""
  local pid="$output"

  bats_run_zsh "source '${OROSHI_ROOT}/tools/term/zsh/config/functions/autoload/download/__lib/killer.zsh' && dl-killer-remote-script $pid \"$url\" >'$BATS_TMP_DIR/kill.sh'"
  run sh "$BATS_TMP_DIR/kill.sh"
  local killStatus="$status"
  kill -- "-$pid" 2>/dev/null || true
  [[ "$killStatus" -eq 0 ]]
}
