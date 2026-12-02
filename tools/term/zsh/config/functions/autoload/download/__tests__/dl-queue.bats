bats_load_library 'helper'

setup() {
  bats_tmp_dir
  bats_mock_env OROSHI_FOLDER_STATE "$BATS_TMP_DIR/state"
  bats_disable_worktree_aware
  mkdir -p "$BATS_TMP_DIR/work" "$BATS_TMP_DIR/bin"

  # The detached process runs in plain sh, where the zsh function mocks do not exist.
  # The fake nohup holds the whole Batch until the "go" file exists.
  # The fake wget logs the start and the end of each URL, and waits for the
  # "release" file. A URL containing "bad" fails. A --spider call is logged apart.
  cat >"$BATS_TMP_DIR/bin/nohup" <<'SCRIPT'
#!/bin/sh
attempts=0
while [ ! -f "$BATS_TMP_DIR/go" ] && [ "$attempts" -lt 100 ]; do
  attempts=$((attempts + 1))
  sleep 0.1
done
exec "$@"
SCRIPT
  cat >"$BATS_TMP_DIR/bin/wget" <<'SCRIPT'
#!/bin/sh
for url; do :; done
case " $* " in
*" --spider "*) echo "$url" >>"$BATS_TMP_DIR/spider-calls"; exit 0 ;;
esac
echo "start $url" >>"$BATS_TMP_DIR/calls"
attempts=0
while [ ! -f "$BATS_TMP_DIR/release" ] && [ "$attempts" -lt 100 ]; do
  attempts=$((attempts + 1))
  sleep 0.1
done
echo "end $url" >>"$BATS_TMP_DIR/calls"
case "$url" in *bad*) exit 8 ;; esac
printf 'hello' >"${url##*/}"
SCRIPT
  chmod +x "$BATS_TMP_DIR/bin/nohup" "$BATS_TMP_DIR/bin/wget"
  bats_mock_env BATS_TMP_DIR "$BATS_TMP_DIR"
  bats_mock_env PATH "$BATS_TMP_DIR/bin:$PATH"

  printf '%s\n' \
    "https://example.com/a.bin" \
    "https://example.com/b.bin" \
    "https://example.com/c.bin" \
    >"$BATS_TMP_DIR/list.txt"
}

teardown() {
  touch "$BATS_TMP_DIR/go" "$BATS_TMP_DIR/release"
}

# Prints the title and the state of each Download, sorted by title
list_states() {
  bats_run_zsh "local line fields rows=(); for line in \${(f)\"\$(dl-list-raw)\"}; do fields=(\"\${(@ps/▮/)line}\"); rows+=(\"\${fields[2]} \${fields[6]}\"); done; print -l \${(o)rows}"
}

# Start a detached Batch of the list file, and fill $ids with the ids of a.bin, b.bin and c.bin
detach_list() {
  bats_run_zsh "cd '$BATS_TMP_DIR/work' && dl --detach --list '$BATS_TMP_DIR/list.txt'"
  [[ "$status" -eq 0 ]]
  detach_output="$output"
  bats_run_zsh "local line fields; for line in \${(f)\"\$(dl-list-raw)\"}; do fields=(\"\${(@ps/▮/)line}\"); print \"\${fields[2]} \${fields[1]}\"; done | sort"
  mapfile -t ids < <(awk '{print $2}' <<<"$output")
}

@test "shows the dl-list table instead of the ids, with each Download queued" {
  detach_list
  [[ "${#ids[@]}" -eq 3 ]]
  [[ "$detach_output" == *"a.bin"* && "$detach_output" == *"c.bin"* ]]
  [[ "$detach_output" != *"${ids[0]}"* ]]

  list_states
  [[ "$output" == "a.bin queued
b.bin queued
c.bin queued" ]]
}

@test "titles a queued Download with the basename of its URL, and probes nothing" {
  detach_list

  list_states
  [[ "$output" == "a.bin queued
b.bin queued
c.bin queued" ]]
  [[ ! -f "$BATS_TMP_DIR/spider-calls" ]]
}

@test "shows one running and two queued once the first item started" {
  detach_list
  touch "$BATS_TMP_DIR/go"
  bats_wait_for_file "$BATS_TMP_DIR/calls"

  list_states
  [[ "$output" == "a.bin running
b.bin queued
c.bin queued" ]]
}

@test "runs the items one at a time, in list order" {
  detach_list
  touch "$BATS_TMP_DIR/go" "$BATS_TMP_DIR/release"
  bats_wait_for_file "$BATS_TMP_DIR/state/dl/${ids[2]}/exit-code.txt"

  [[ "$(cat "$BATS_TMP_DIR/calls")" == "start https://example.com/a.bin
end https://example.com/a.bin
start https://example.com/b.bin
end https://example.com/b.bin
start https://example.com/c.bin
end https://example.com/c.bin" ]]
}

@test "writes the pid of each item, apart from the pid of the Batch" {
  detach_list
  touch "$BATS_TMP_DIR/go"
  bats_wait_for_file "$BATS_TMP_DIR/state/dl/${ids[0]}/pid"

  local batchPid="$(jq '.pid' "$BATS_TMP_DIR/state/dl/${ids[0]}/meta.json")"
  local itemPid="$(cat "$BATS_TMP_DIR/state/dl/${ids[0]}/pid")"
  [[ "$itemPid" =~ ^[0-9]+$ ]]
  [[ "$itemPid" != "$batchPid" ]]
}

@test "freezes a finished item as done, a failing one as failed, and still runs the next" {
  printf '%s\n' \
    "https://example.com/a.bin" \
    "https://example.com/bad.bin" \
    "https://example.com/c.bin" \
    >"$BATS_TMP_DIR/list.txt"
  detach_list
  touch "$BATS_TMP_DIR/go" "$BATS_TMP_DIR/release"
  bats_wait_for_file "$BATS_TMP_DIR/state/dl/${ids[2]}/exit-code.txt"
  sleep 0.3

  list_states
  [[ "$output" == "a.bin done
bad.bin failed
c.bin done" ]]
}

@test "skips a Download whose folder holds a cancelled marker, and writes no exit code" {
  detach_list
  touch "$BATS_TMP_DIR/state/dl/${ids[1]}/cancelled"
  touch "$BATS_TMP_DIR/go" "$BATS_TMP_DIR/release"
  bats_wait_for_file "$BATS_TMP_DIR/state/dl/${ids[2]}/exit-code.txt"

  [[ ! -f "$BATS_TMP_DIR/state/dl/${ids[1]}/exit-code.txt" ]]
  [[ ! -f "$BATS_TMP_DIR/state/dl/${ids[1]}/pid" ]]
  [[ "$(cat "$BATS_TMP_DIR/calls")" != *"b.bin"* ]]
}

@test "freezes a queued Download as failed when its Batch died before reaching it" {
  detach_list
  local batchPid="$(jq '.pid' "$BATS_TMP_DIR/state/dl/${ids[0]}/meta.json")"
  kill "$batchPid"
  sleep 0.2

  list_states
  [[ "$output" == "a.bin failed
b.bin failed
c.bin failed" ]]
}

@test "dl-cancel on a queued item freezes it cancelled, and the Batch still runs the next one" {
  detach_list
  bats_run_zsh "dl-cancel '${ids[1]}'"
  [[ "$status" -eq 0 ]]
  touch "$BATS_TMP_DIR/go" "$BATS_TMP_DIR/release"
  bats_wait_for_file "$BATS_TMP_DIR/state/dl/${ids[2]}/exit-code.txt"
  sleep 0.3

  [[ "$(cat "$BATS_TMP_DIR/calls")" != *"b.bin"* ]]
  [[ "$(cat "$BATS_TMP_DIR/calls")" == *"end https://example.com/c.bin"* ]]
  list_states
  [[ "$output" == "a.bin done
b.bin cancelled
c.bin done" ]]
}

# Wait until the log of the fake wget holds the line
# $1 line
wait_for_call() {
  local attempt
  for attempt in {1..50}; do
    grep --quiet --fixed-strings --line-regexp "$1" "$BATS_TMP_DIR/calls" 2>/dev/null && return 0
    sleep 0.1
  done
  return 1
}

@test "dl-cancel on the running item stops it, and the Batch starts the next one" {
  detach_list
  touch "$BATS_TMP_DIR/go"
  wait_for_call "start https://example.com/a.bin"
  printf 'partial' >"$BATS_TMP_DIR/work/a.bin"
  list_states
  [[ "$output" == *"a.bin running"* ]]

  bats_run_zsh "dl-cancel '${ids[0]}'"
  [[ "$status" -eq 0 ]]
  wait_for_call "start https://example.com/b.bin"

  list_states
  [[ "$output" == "a.bin cancelled
b.bin running
c.bin queued" ]]
  [[ "$(cat "$BATS_TMP_DIR/calls")" != *"end https://example.com/a.bin"* ]]
  [[ "$(<"$BATS_TMP_DIR/work/a.bin")" == "partial" ]]
}

@test "dl-cancel on an item that just started kills it, even when its state is still queued" {
  detach_list
  touch "$BATS_TMP_DIR/go"
  wait_for_call "start https://example.com/a.bin"

  bats_run_zsh "dl-cancel '${ids[0]}'"
  [[ "$status" -eq 0 ]]
  wait_for_call "start https://example.com/b.bin"

  list_states
  [[ "$output" == "a.bin cancelled
b.bin running
c.bin queued" ]]
  [[ "$(cat "$BATS_TMP_DIR/calls")" != *"end https://example.com/a.bin"* ]]
}

# Succeed when the process is gone or a zombie
is_stopped() {
  local state
  state="$(ps -o stat= -p "$1" 2>/dev/null)" || return 0
  [[ -z "$state" || "$state" == Z* ]]
}

# Wait until the process is gone or a zombie
wait_for_stop() {
  local attempt
  for attempt in {1..50}; do
    is_stopped "$1" && return 0
    sleep 0.1
  done
  return 1
}

@test "dl-cancel --all stops the Batch and the running item, and freezes 3 Downloads as cancelled" {
  detach_list
  touch "$BATS_TMP_DIR/go"
  wait_for_call "start https://example.com/a.bin"
  local batchPid="$(jq --raw-output '.pid' "$BATS_TMP_DIR/state/dl/${ids[0]}/meta.json")"
  local itemPid="$(<"$BATS_TMP_DIR/state/dl/${ids[0]}/pid")"

  bats_run_zsh "dl-cancel --all"
  [[ "$status" -eq 0 ]]
  wait_for_stop "$batchPid"
  wait_for_stop "$itemPid"

  list_states
  [[ "$output" == "a.bin cancelled
b.bin cancelled
c.bin cancelled" ]]
}

@test "dl-cancel --all starts no item afterwards" {
  detach_list
  touch "$BATS_TMP_DIR/go"
  wait_for_call "start https://example.com/a.bin"

  bats_run_zsh "dl-cancel --all"
  touch "$BATS_TMP_DIR/release"
  sleep 1

  [[ "$(cat "$BATS_TMP_DIR/calls")" == "start https://example.com/a.bin" ]]
}

@test "dl-cancel --all prints one line per Download, then the count" {
  detach_list
  touch "$BATS_TMP_DIR/go"
  wait_for_call "start https://example.com/a.bin"

  bats_run_zsh "dl-cancel --all"
  [[ "$(grep --count "^Cancelled Download " <<<"$output")" == "3" ]]
  [[ "$output" == *"Cancelled Download ${ids[0]}"* ]]
  [[ "$output" == *"Cancelled Download ${ids[1]}"* ]]
  [[ "$output" == *"Cancelled Download ${ids[2]}"* ]]
  [[ "${output##*$'\n'}" == "Cancelled 3 Downloads" ]]
  [[ "$output" != *"example.com"* ]]
}

@test "dl-cancel --all leaves an ended Download alone" {
  detach_list
  bats_run_zsh "source '${OROSHI_ROOT}/tools/term/zsh/config/functions/autoload/download/__lib/meta.zsh' \
    && __dlMetaCreate --id 20260101-0930-end --title old.bin --source https://example.com/old.bin \
      --engine wget --host local --destination '$BATS_TMP_DIR/work' \
    && __dlMetaFreeze 20260101-0930-end done 100"

  bats_run_zsh "dl-cancel --all"
  [[ "$status" -eq 0 ]]
  [[ "$output" != *"20260101-0930-end"* ]]
  [[ "$output" == *"Cancelled 3 Downloads" ]]
  [[ "$(jq --raw-output '.state' "$BATS_TMP_DIR/state/dl/20260101-0930-end/meta.json")" == "done" ]]
}

@test "dl-cancel --all says so when nothing is queued or running" {
  bats_run_zsh "mkdir -p '$BATS_TMP_DIR/state/dl' && dl-cancel --all"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "No queued or running Download" ]]
}
