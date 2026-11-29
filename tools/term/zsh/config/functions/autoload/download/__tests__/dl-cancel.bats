bats_load_library 'helper'

setup() {
  bats_tmp_dir
  bats_mock_env OROSHI_FOLDER_STATE "$BATS_TMP_DIR/state"
  bats_disable_worktree_aware
  mkdir -p "$BATS_TMP_DIR/work"
  sourcePrefix="source '${OROSHI_ROOT}/tools/term/zsh/config/functions/autoload/download/__lib/meta.zsh'"
  livePids=()
  childPidFile="$BATS_TMP_DIR/child.pid"
}

teardown() {
  local pid
  for pid in "${livePids[@]}"; do
    kill -- "-$pid" 2>/dev/null || kill "$pid" 2>/dev/null || true
  done
}

# Create a Download folder with its meta.json, whose source is the URL of file.bin
# $1 id, $2 pid
create_download() {
  bats_run_zsh "$sourcePrefix && dl-meta-create \
    --id '$1' \
    --title 'file.bin' \
    --source 'https://example.com/file.bin?token=secret' \
    --engine wget \
    --host local \
    --destination '$BATS_TMP_DIR/work' \
    --total '100' \
    --pid '$2'"
}

# Start a process group (setsid) with a child, and a command line that contains the URL
start_process_group() {
  setsid sh -c 'sleep 31 & echo $! >"$1"; wait # https://example.com/file.bin?token=secret' \
    sh "$childPidFile" &
  livePid=$!
  livePids+=("$livePid")
  bats_wait_for_file "$childPidFile"
  childPid="$(<"$childPidFile")"
}

# Start a process group whose command line does not contain the URL
start_unrelated_process() {
  setsid sh -c 'sleep 32; : unrelated' &
  livePid=$!
  livePids+=("$livePid")
}

# A zombie still answers to kill -0, so read its state
is_running() {
  local state
  state="$(ps -o stat= -p "$1" 2>/dev/null)" || return 1
  [[ -n "$state" && "$state" != Z* ]]
}

# Succeed when the process is gone or a zombie
is_stopped() {
  is_running "$1" && return 1
  return 0
}

@test "kills the process and its child" {
  start_process_group
  create_download 20260101-0930-aaa "$livePid"

  bats_run_zsh "dl-cancel 20260101-0930-aaa"
  [[ "$status" -eq 0 ]]

  local attempt
  for attempt in {1..50}; do
    is_running "$livePid" || is_running "$childPid" || break
    sleep 0.1
  done
  is_stopped "$livePid"
  is_stopped "$childPid"
}

@test "sets the state to cancelled" {
  start_process_group
  create_download 20260101-0930-aaa "$livePid"

  bats_run_zsh "dl-cancel 20260101-0930-aaa"
  [[ "$(jq --raw-output '.state' "$BATS_TMP_DIR/state/dl/20260101-0930-aaa/meta.json")" == "cancelled" ]]
  [[ "$(jq --raw-output '.pid' "$BATS_TMP_DIR/state/dl/20260101-0930-aaa/meta.json")" == "null" ]]
}

@test "shows cancelled in dl-list-raw" {
  start_process_group
  create_download 20260101-0930-aaa "$livePid"

  bats_run_zsh "dl-cancel 20260101-0930-aaa && dl-list-raw"
  [[ "$output" == *"▮cancelled▮"* ]]
}

@test "keeps the partial file" {
  start_process_group
  create_download 20260101-0930-aaa "$livePid"
  printf '%040d' 0 >"$BATS_TMP_DIR/work/file.bin"

  bats_run_zsh "dl-cancel 20260101-0930-aaa"
  [[ -f "$BATS_TMP_DIR/work/file.bin" ]]
}

@test "refuses to kill a pid whose command line does not contain the URL" {
  start_unrelated_process
  create_download 20260101-0930-aaa "$livePid"

  bats_run_zsh "dl-cancel 20260101-0930-aaa"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"not killed"* ]]
  is_running "$livePid"
  [[ "$(jq --raw-output '.state' "$BATS_TMP_DIR/state/dl/20260101-0930-aaa/meta.json")" == "running" ]]
}

@test "does not print the URL" {
  start_unrelated_process
  create_download 20260101-0930-aaa "$livePid"

  bats_run_zsh "dl-cancel 20260101-0930-aaa"
  [[ "$output" != *"token=secret"* ]]
}

@test "fails with a message on an unknown id" {
  bats_run_zsh "dl-cancel 20260101-0930-zzz"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"No Download"* ]]
}

@test "fails with a message on a Download already ended" {
  create_download 20260101-0930-aaa 999999
  bats_run_zsh "$sourcePrefix && dl-meta-freeze 20260101-0930-aaa done 100 && dl-cancel 20260101-0930-aaa"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"already ended"* ]]
}

@test "fails with a message when no id is given" {
  bats_run_zsh "dl-cancel"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"Usage"* ]]
}
