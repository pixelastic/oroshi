bats_load_library 'helper'

setup() {
  bats_tmp_dir
  bats_mock_env OROSHI_FOLDER_STATE "$BATS_TMP_DIR/state"
  bats_disable_worktree_aware
  mkdir -p "$BATS_TMP_DIR/work" "$BATS_TMP_DIR/bin"

  # The fake wget answers the probe, and logs each probe call. A "spider-fail" file makes it fail.
  cat >"$BATS_TMP_DIR/bin/wget" <<'SCRIPT'
#!/bin/sh
echo "$*" >>"$BATS_TMP_DIR/spider-calls"
test -f "$BATS_TMP_DIR/spider-fail" && exit 1
echo "  Content-Length: 200" >&2
SCRIPT
  chmod +x "$BATS_TMP_DIR/bin/wget"
  bats_mock_env BATS_TMP_DIR "$BATS_TMP_DIR"
  bats_mock_env PATH "$BATS_TMP_DIR/bin:$PATH"
  sourcePrefix="source '${OROSHI_ROOT}/tools/term/zsh/config/functions/autoload/download/__lib/meta.zsh'"
  livePids=()
}

teardown() {
  local pid
  for pid in "${livePids[@]}"; do
    kill "$pid" 2>/dev/null || true
  done
}

# Create a Download folder with its meta.json
# $1 id, $2 title, $3 start time, $4 pid, $5 total bytes
create_download() {
  bats_run_zsh "$sourcePrefix && __dlMetaCreate \
    --id '$1' \
    --title '$2' \
    --source 'https://example.com/$2?token=secret' \
    --engine wget \
    --host local \
    --destination '$BATS_TMP_DIR/work' \
    --total '$5' \
    --pid '$4'"

  local meta="$BATS_TMP_DIR/state/dl/$1/meta.json"
  jq --arg start "$3" '.startedAt = $start' "$meta" >"$meta.tmp"
  mv "$meta.tmp" "$meta"
}

# Start a process whose command line contains the URL of the Download
start_live_process() {
  sh -c 'sleep 30 # https://example.com/'"$1"'?token=secret' &
  livePids+=("$!")
  livePid=$!
}

list_raw() {
  bats_run_zsh "dl-list-raw"
}

@test "lists a running Download with bytes done from the partial file size" {
  start_live_process file.bin
  create_download 20260101-0930-aaa file.bin 2026-01-01T09:30:00+00:00 "$livePid" 100
  printf '%040d' 0 >"$BATS_TMP_DIR/work/file.bin"

  list_raw
  [[ "$status" -eq 0 ]]
  [[ "$output" == "20260101-0930-aaa▮file.bin▮wget▮local▮$BATS_TMP_DIR/work▮running▮40▮100▮40▮2026-01-01T09:30:00+00:00▮" ]]
}

@test "shows done for a Download with exit code 0" {
  create_download 20260101-0930-aaa file.bin 2026-01-01T09:30:00+00:00 999999 100
  printf '%0100d' 0 >"$BATS_TMP_DIR/work/file.bin"
  echo 0 >"$BATS_TMP_DIR/state/dl/20260101-0930-aaa/exit-code.txt"

  list_raw
  [[ "$output" == *"▮done▮100▮100▮100▮"* ]]
}

@test "shows failed for an exit code other than 0" {
  create_download 20260101-0930-aaa file.bin 2026-01-01T09:30:00+00:00 999999 100
  printf '%020d' 0 >"$BATS_TMP_DIR/work/file.bin"
  echo 8 >"$BATS_TMP_DIR/state/dl/20260101-0930-aaa/exit-code.txt"

  list_raw
  [[ "$output" == *"▮failed▮20▮100▮20▮"* ]]
}

@test "shows failed for a vanished process, without exit code, below the total" {
  create_download 20260101-0930-aaa file.bin 2026-01-01T09:30:00+00:00 999999 100
  printf '%020d' 0 >"$BATS_TMP_DIR/work/file.bin"

  list_raw
  [[ "$output" == *"▮failed▮20▮100▮20▮"* ]]
}

@test "shows done for a vanished process, without exit code, with a complete file" {
  create_download 20260101-0930-aaa file.bin 2026-01-01T09:30:00+00:00 999999 100
  printf '%0100d' 0 >"$BATS_TMP_DIR/work/file.bin"

  list_raw
  [[ "$output" == *"▮done▮100▮100▮100▮"* ]]
}

@test "shows ended for a vanished process with an unknown total" {
  create_download 20260101-0930-aaa file.bin 2026-01-01T09:30:00+00:00 999999 ''
  printf '%020d' 0 >"$BATS_TMP_DIR/work/file.bin"

  list_raw
  [[ "$output" == *"▮ended▮20▮▮▮"* ]]
}

@test "freezes the final state so the next call reads only meta.json" {
  create_download 20260101-0930-aaa file.bin 2026-01-01T09:30:00+00:00 999999 100
  printf '%0100d' 0 >"$BATS_TMP_DIR/work/file.bin"
  local folder="$BATS_TMP_DIR/state/dl/20260101-0930-aaa"
  echo 0 >"$folder/exit-code.txt"
  list_raw

  # Without the exit code and the file, a fresh read would say failed
  rm "$folder/exit-code.txt" "$BATS_TMP_DIR/work/file.bin"
  list_raw

  [[ "$(jq --raw-output '.state' "$folder/meta.json")" == "done" ]]
  [[ "$output" == *"▮done▮100▮100▮100▮"* ]]
}

@test "prints nothing, and exits 0, when no Download exists" {
  list_raw
  [[ "$status" -eq 0 ]]
  [[ "$output" == "" ]]
}

@test "sorts Downloads newest first" {
  create_download 20260101-0930-aaa old.bin 2026-01-01T09:30:00+00:00 999999 ''
  create_download 20260102-0930-bbb new.bin 2026-01-02T09:30:00+00:00 999999 ''
  create_download 20260101-1030-ccc middle.bin 2026-01-01T10:30:00+00:00 999999 ''

  list_raw
  local lines=()
  mapfile -t lines <<<"$output"
  [[ "${lines[0]}" == 20260102-0930-bbb▮* ]]
  [[ "${lines[1]}" == 20260101-1030-ccc▮* ]]
  [[ "${lines[2]}" == 20260101-0930-aaa▮* ]]
}

@test "keeps a Download without pid running, because it has not started yet" {
  create_download 20260101-0930-aaa file.bin 2026-01-01T09:30:00+00:00 '' 100

  list_raw
  [[ "$output" == *"▮running▮0▮100▮0▮"* ]]
}

# Turn a created Download into a queued one of a Batch
make_queued() {
  local metaFile="$BATS_TMP_DIR/state/dl/$1/meta.json"
  jq '.state = "queued"' "$metaFile" >"$metaFile.tmp"
  mv "$metaFile.tmp" "$metaFile"
}

@test "keeps a queued Download queued while the process of its Batch has not started it" {
  start_live_process file.bin
  create_download 20260101-0930-aaa file.bin 2026-01-01T09:30:00+00:00 "$livePid" 100
  make_queued 20260101-0930-aaa

  list_raw
  [[ "$output" == *"▮queued▮"* ]]
}

@test "shows a queued Download as running once its pid file exists" {
  start_live_process file.bin
  local batchPid="$livePid"
  create_download 20260101-0930-aaa file.bin 2026-01-01T09:30:00+00:00 "$batchPid" 100
  make_queued 20260101-0930-aaa
  start_live_process file.bin
  echo "$livePid" >"$BATS_TMP_DIR/state/dl/20260101-0930-aaa/pid"

  list_raw
  [[ "$output" == *"▮running▮"* ]]
}

@test "reads a running Download from its pid file, not from the pid of its Batch" {
  create_download 20260101-0930-aaa file.bin 2026-01-01T09:30:00+00:00 999999 100
  start_live_process file.bin
  echo "$livePid" >"$BATS_TMP_DIR/state/dl/20260101-0930-aaa/pid"

  list_raw
  [[ "$output" == *"▮running▮"* ]]
}

@test "freezes a queued Download as done when its exit code is 0" {
  create_download 20260101-0930-aaa file.bin 2026-01-01T09:30:00+00:00 999999 100
  make_queued 20260101-0930-aaa
  echo 999999 >"$BATS_TMP_DIR/state/dl/20260101-0930-aaa/pid"
  printf '%0100d' 0 >"$BATS_TMP_DIR/work/file.bin"
  echo 0 >"$BATS_TMP_DIR/state/dl/20260101-0930-aaa/exit-code.txt"

  list_raw
  [[ "$output" == *"▮done▮100▮200▮100▮"* ]]
}

@test "freezes a queued Download as failed when its Batch is gone before it started" {
  create_download 20260101-0930-aaa file.bin 2026-01-01T09:30:00+00:00 999999 100
  make_queued 20260101-0930-aaa

  list_raw
  [[ "$output" == *"▮failed▮"* ]]
}

# A queued Download that a Batch has started, with a placeholder title and no total
# $1 id, $2 placeholder title, $3 pid of the item
make_started() {
  local metaFile="$BATS_TMP_DIR/state/dl/$1/meta.json"
  jq \
    --arg title "$2" \
    '.state = "queued" | .title = $title | .bytesTotal = null' "$metaFile" >"$metaFile.tmp"
  mv "$metaFile.tmp" "$metaFile"
  echo "$3" >"$BATS_TMP_DIR/state/dl/$1/pid"
}

@test "probes a started item, and stores its title and its total in meta.json" {
  start_live_process file.bin
  create_download 20260101-0930-aaa file.bin 2026-01-01T09:30:00+00:00 "$livePid" ''
  make_started 20260101-0930-aaa placeholder "$livePid"

  list_raw
  [[ "$output" == "20260101-0930-aaa▮file.bin▮wget▮local▮"*"▮running▮0▮200▮0▮2026-01-01T09:30:00+00:00▮" ]]
  [[ "$(jq --raw-output '[.title, .bytesTotal] | join(" ")' "$BATS_TMP_DIR/state/dl/20260101-0930-aaa/meta.json")" == "file.bin 200" ]]
}

@test "computes the percent of a started item from the probed total" {
  start_live_process file.bin
  create_download 20260101-0930-aaa file.bin 2026-01-01T09:30:00+00:00 "$livePid" ''
  make_started 20260101-0930-aaa file.bin "$livePid"
  printf '%050d' 0 >"$BATS_TMP_DIR/work/file.bin"

  list_raw
  [[ "$output" == *"▮running▮50▮200▮25▮"* ]]
}

@test "does not probe again at the next refresh" {
  start_live_process file.bin
  create_download 20260101-0930-aaa file.bin 2026-01-01T09:30:00+00:00 "$livePid" ''
  make_started 20260101-0930-aaa placeholder "$livePid"

  list_raw
  list_raw
  [[ "$(wc --lines <"$BATS_TMP_DIR/spider-calls")" -eq 1 ]]
}

@test "never probes a queued item that has not started" {
  start_live_process file.bin
  create_download 20260101-0930-aaa file.bin 2026-01-01T09:30:00+00:00 "$livePid" ''
  make_queued 20260101-0930-aaa

  list_raw
  [[ ! -f "$BATS_TMP_DIR/spider-calls" ]]
  [[ "$output" == *"▮queued▮"* ]]
}

@test "keeps the title of an engine without a probe" {
  start_live_process file.bin
  create_download 20260101-0930-aaa file.bin 2026-01-01T09:30:00+00:00 "$livePid" ''
  make_started 20260101-0930-aaa placeholder "$livePid"
  local metaFile="$BATS_TMP_DIR/state/dl/20260101-0930-aaa/meta.json"
  jq '.engine = "youtube"' "$metaFile" >"$metaFile.tmp"
  mv "$metaFile.tmp" "$metaFile"

  list_raw
  [[ ! -f "$BATS_TMP_DIR/spider-calls" ]]
  [[ "$output" == "20260101-0930-aaa▮placeholder▮youtube▮"* ]]
}

@test "keeps the title when the probe fails, and does not fail the refresh" {
  touch "$BATS_TMP_DIR/spider-fail"
  start_live_process file.bin
  create_download 20260101-0930-aaa file.bin 2026-01-01T09:30:00+00:00 "$livePid" ''
  make_started 20260101-0930-aaa file.bin "$livePid"

  list_raw
  [[ "$status" -eq 0 ]]
  [[ "$output" == "20260101-0930-aaa▮file.bin▮wget▮local▮$BATS_TMP_DIR/work▮running▮0▮▮▮"* ]]
}

@test "prints the place of a Download in its Batch as last field" {
  bats_run_zsh "$sourcePrefix && __dlMetaCreate \
    --id 20260101-0930-aaa \
    --title item.bin \
    --source 'https://example.com/item.bin' \
    --engine wget \
    --host local \
    --destination /tmp/work \
    --state queued \
    --batch-index 2 \
    --batch-size 3"

  list_raw
  [[ "$output" == *"▮queued▮"*"▮2" ]]
}
