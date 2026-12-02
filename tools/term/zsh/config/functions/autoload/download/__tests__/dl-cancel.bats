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
  bats_run_zsh "$sourcePrefix && __dlMetaCreate \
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
  bats_run_zsh "$sourcePrefix && __dlMetaFreeze 20260101-0930-aaa done 100 && dl-cancel 20260101-0930-aaa"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"already ended"* ]]
}

# Create a queued Download folder, as a Batch that has not reached it yet
# $1 id
create_queued_download() {
  bats_run_zsh "$sourcePrefix && __dlMetaCreate \
    --id '$1' \
    --title 'file.bin' \
    --source 'https://example.com/file.bin?token=secret' \
    --engine wget \
    --host local \
    --destination '$BATS_TMP_DIR/work' \
    --state queued"
}

@test "freezes a queued Download as cancelled, and writes the marker" {
  create_queued_download 20260101-0930-aaa

  bats_run_zsh "dl-cancel 20260101-0930-aaa"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "Cancelled Download 20260101-0930-aaa" ]]
  [[ -f "$BATS_TMP_DIR/state/dl/20260101-0930-aaa/cancelled" ]]
  [[ "$(jq --raw-output '.state' "$BATS_TMP_DIR/state/dl/20260101-0930-aaa/meta.json")" == "cancelled" ]]
}

@test "shows a cancelled queued Download as cancelled in dl-list-raw" {
  create_queued_download 20260101-0930-aaa

  bats_run_zsh "dl-cancel 20260101-0930-aaa && dl-list-raw"
  [[ "$output" == *"▮cancelled▮"* ]]
}

@test "does not print the URL when it cancels a queued Download" {
  create_queued_download 20260101-0930-aaa

  bats_run_zsh "dl-cancel 20260101-0930-aaa"
  [[ "$output" != *"token=secret"* ]]
}

@test "does not freeze a queued Download whose pid file points to another command" {
  create_queued_download 20260101-0930-aaa
  echo "$$" >"$BATS_TMP_DIR/state/dl/20260101-0930-aaa/pid"

  bats_run_zsh "dl-cancel 20260101-0930-aaa"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"not killed"* ]]
  [[ "$output" != *"token=secret"* ]]
  [[ -f "$BATS_TMP_DIR/state/dl/20260101-0930-aaa/cancelled" ]]
  [[ "$(jq --raw-output '.state' "$BATS_TMP_DIR/state/dl/20260101-0930-aaa/meta.json")" == "queued" ]]
}

@test "fails with a message when no id is given" {
  bats_run_zsh "dl-cancel"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"Usage"* ]]
}

# Installs a fake fzf executable in the PATH. It records its arguments and its
# input, then prints the input lines that match $FZF_PICK, or aborts when it is empty.
setup_fzf() {
  mkdir -p "$BATS_TMP_DIR/bin"
  cat >"$BATS_TMP_DIR/bin/fzf" <<'SCRIPT'
#!/usr/bin/env bash
echo "$*" >"$BATS_TMP_DIR/fzf-args"
cat >"$BATS_TMP_DIR/fzf-input"
[[ -z "$FZF_PICK" ]] && exit 130
grep -E "$FZF_PICK" "$BATS_TMP_DIR/fzf-input"
SCRIPT
  chmod +x "$BATS_TMP_DIR/bin/fzf"
  bats_mock_env BATS_TMP_DIR "$BATS_TMP_DIR"
  bats_mock_env PATH "$BATS_TMP_DIR/bin:$PATH"
}

# Run a zsh command in a pseudo terminal, because the picker needs one
# $1 command, without single quotes
run_in_terminal() {
  bats_run_zsh "script --quiet --return --command \"zsh -c '$1'\" /dev/null"
}

@test "cancels the Download chosen in fzf" {
  setup_fzf
  start_process_group
  create_download 20260101-0930-aaa "$livePid"
  bats_mock_env FZF_PICK "20260101-0930-aaa"

  run_in_terminal "dl-cancel"
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"Cancelled Download 20260101-0930-aaa"* ]]
  [[ "$(jq --raw-output '.state' "$BATS_TMP_DIR/state/dl/20260101-0930-aaa/meta.json")" == "cancelled" ]]
}

@test "cancels each Download when several are chosen" {
  setup_fzf
  start_process_group
  local firstPid="$livePid"
  create_download 20260101-0930-aaa "$firstPid"
  childPidFile="$BATS_TMP_DIR/child2.pid"
  start_process_group
  create_download 20260101-0931-bbb "$livePid"
  bats_mock_env FZF_PICK "aaa|bbb"

  run_in_terminal "dl-cancel"
  [[ "$status" -eq 0 ]]
  [[ "$(jq --raw-output '.state' "$BATS_TMP_DIR/state/dl/20260101-0930-aaa/meta.json")" == "cancelled" ]]
  [[ "$(jq --raw-output '.state' "$BATS_TMP_DIR/state/dl/20260101-0931-bbb/meta.json")" == "cancelled" ]]
}

@test "cancels nothing when fzf is aborted" {
  setup_fzf
  start_process_group
  create_download 20260101-0930-aaa "$livePid"
  bats_mock_env FZF_PICK ""

  run_in_terminal "dl-cancel"
  [[ "$status" -eq 0 ]]
  is_running "$livePid"
  [[ "$(jq --raw-output '.state' "$BATS_TMP_DIR/state/dl/20260101-0930-aaa/meta.json")" == "running" ]]
}

@test "cancels a queued and a running Download when both are chosen" {
  setup_fzf
  start_process_group
  create_download 20260101-0930-aaa "$livePid"
  create_queued_download 20260101-0931-bbb
  bats_mock_env FZF_PICK "aaa|bbb"

  run_in_terminal "dl-cancel"
  [[ "$status" -eq 0 ]]
  [[ "$(jq --raw-output '.state' "$BATS_TMP_DIR/state/dl/20260101-0930-aaa/meta.json")" == "cancelled" ]]
  [[ "$(jq --raw-output '.state' "$BATS_TMP_DIR/state/dl/20260101-0931-bbb/meta.json")" == "cancelled" ]]
}

@test "offers queued and running Downloads to fzf, not ended ones" {
  setup_fzf
  start_process_group
  create_download 20260101-0930-aaa "$livePid"
  create_queued_download 20260101-0931-bbb
  create_download 20260101-0932-ccc 999999
  bats_run_zsh "$sourcePrefix && __dlMetaFreeze 20260101-0932-ccc done 100"
  bats_mock_env FZF_PICK ""

  run_in_terminal "dl-cancel"
  [[ "$(<"$BATS_TMP_DIR/fzf-input")" == *"20260101-0930-aaa:file.bin"* ]]
  [[ "$(<"$BATS_TMP_DIR/fzf-input")" == *"20260101-0931-bbb:file.bin queued"* ]]
  [[ "$(<"$BATS_TMP_DIR/fzf-input")" != *"ccc"* ]]
}

@test "fails with a message when no Download is queued or running" {
  setup_fzf
  bats_run_zsh "mkdir -p '$BATS_TMP_DIR/state/dl'"

  run_in_terminal "dl-cancel"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"No queued or running Download"* ]]
}

@test "the preview of a queued Download shows its metadata" {
  create_queued_download 20260101-0930-aaa

  bats_run_zsh "dl-cancel --preview 20260101-0930-aaa"
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"queued"* ]]
  [[ "$output" == *"wget"* ]]
  [[ "$output" != *"token=secret"* ]]
}

@test "fails with a usage message when there is no terminal and no id" {
  setup_fzf
  start_process_group
  create_download 20260101-0930-aaa "$livePid"

  bats_run_zsh "dl-cancel"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"Usage"* ]]
  [[ ! -f "$BATS_TMP_DIR/fzf-args" ]]
}

@test "the preview shows the metadata and the last lines of the log" {
  start_process_group
  create_download 20260101-0930-aaa "$livePid"
  seq 1 40 | sed 's/^/log line /' >"$BATS_TMP_DIR/state/dl/20260101-0930-aaa/output.log"

  bats_run_zsh "dl-cancel --preview 20260101-0930-aaa"
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"https://example.com/file.bin"* ]]
  [[ "$output" == *"wget"* ]]
  [[ "$output" == *"local"* ]]
  [[ "$output" == *"$BATS_TMP_DIR/work"* ]]
  [[ "$output" == *"running"* ]]
  [[ "$output" == *"log line 40"* ]]
  [[ "$output" != *"log line 1"$'\n'* ]]
}

@test "the preview does not print the query string of the URL" {
  create_download 20260101-0930-aaa 999999

  bats_run_zsh "dl-cancel --preview 20260101-0930-aaa"
  [[ "$output" != *"token=secret"* ]]
}

# Create a Download of a Batch, whose meta.json holds the pid of the Batch
# $1 id, $2 pid of the Batch, $3 state
create_batch_download() {
  bats_run_zsh "$sourcePrefix && __dlMetaCreate \
    --id '$1' \
    --title 'file.bin' \
    --source 'https://example.com/file.bin?token=secret' \
    --engine wget \
    --host local \
    --destination '$BATS_TMP_DIR/work' \
    --batch-index 1 \
    --batch-size 3 \
    --state '$3' \
    --pid '$2'"
}

@test "kills the process of the pid file, not the Batch of meta.json" {
  start_process_group
  local itemPid="$livePid"
  childPidFile="$BATS_TMP_DIR/batch-child.pid"
  start_process_group
  local batchPid="$livePid"
  create_batch_download 20260101-0930-aaa "$batchPid" running
  echo "$itemPid" >"$BATS_TMP_DIR/state/dl/20260101-0930-aaa/pid"

  bats_run_zsh "dl-cancel 20260101-0930-aaa"
  [[ "$status" -eq 0 ]]
  sleep 0.3
  is_stopped "$itemPid"
  is_running "$batchPid"
  [[ "$(jq --raw-output '.state' "$BATS_TMP_DIR/state/dl/20260101-0930-aaa/meta.json")" == "cancelled" ]]
}

@test "does not kill a pid file that points to another command, and says so" {
  start_unrelated_process
  create_batch_download 20260101-0930-aaa "$$" running
  echo "$livePid" >"$BATS_TMP_DIR/state/dl/20260101-0930-aaa/pid"

  bats_run_zsh "dl-cancel 20260101-0930-aaa"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"not the process of Download 20260101-0930-aaa, not killed"* ]]
  is_running "$livePid"
  [[ "$(jq --raw-output '.state' "$BATS_TMP_DIR/state/dl/20260101-0930-aaa/meta.json")" == "running" ]]
}

@test "says there is no process when a running Download of a Batch has no pid file" {
  start_process_group
  create_batch_download 20260101-0930-aaa "$livePid" running

  bats_run_zsh "dl-cancel 20260101-0930-aaa"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"has no process, not killed"* ]]
  is_running "$livePid"
}

@test "kills a queued Download whose item started in between" {
  start_process_group
  local itemPid="$livePid"
  create_batch_download 20260101-0930-aaa "$$" queued
  echo "$itemPid" >"$BATS_TMP_DIR/state/dl/20260101-0930-aaa/pid"

  bats_run_zsh "dl-cancel 20260101-0930-aaa"
  [[ "$status" -eq 0 ]]
  sleep 0.3
  is_stopped "$itemPid"
  [[ "$(jq --raw-output '.state' "$BATS_TMP_DIR/state/dl/20260101-0930-aaa/meta.json")" == "cancelled" ]]
}
