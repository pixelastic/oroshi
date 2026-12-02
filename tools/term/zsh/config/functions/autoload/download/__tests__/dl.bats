bats_load_library 'helper'

setup() {
  bats_tmp_dir
  bats_mock_env OROSHI_FOLDER_STATE "$BATS_TMP_DIR/state"
  bats_disable_worktree_aware
  mkdir -p "$BATS_TMP_DIR/work"

  # wget reports a size of 5 bytes to --spider, and otherwise writes 5 bytes
  # in the current folder, named after the URL without its query string
  wget() {
    local url="" arg
    for arg in "$@"; do url="$arg"; done

    if [[ " $* " == *" --spider "* ]]; then
      echo "  Content-Length: 5" >&2
      return 0
    fi

    local name="${url%%\?*}"
    printf 'hello' >"${name##*/}"
  }
  bats_mock wget
}

run_dl() {
  bats_run_zsh "cd '$BATS_TMP_DIR/work' && dl $*"
}

meta_file() {
  local metas=("$BATS_TMP_DIR"/state/dl/*/meta.json)
  echo "${metas[0]}"
}

@test "downloads the file into the current folder" {
  run_dl "https://example.com/file.bin"
  [[ "$status" -eq 0 ]]
  [[ "$(cat "$BATS_TMP_DIR/work/file.bin")" == "hello" ]]
}

@test "writes the log, the exit code and the metadata of the Download" {
  run_dl "https://example.com/file.bin"

  local folder="$(dirname "$(meta_file)")"
  [[ -f "$folder/meta.json" ]]
  [[ -f "$folder/output.log" ]]
  [[ "$(cat "$folder/exit-code.txt")" == "0" ]]
}

@test "writes a meta.json with engine, source, host and destination" {
  run_dl "https://example.com/file.bin"

  local meta="$(meta_file)"
  [[ "$(jq --raw-output '.engine' "$meta")" == "wget" ]]
  [[ "$(jq --raw-output '.source' "$meta")" == "https://example.com/file.bin" ]]
  [[ "$(jq --raw-output '.host' "$meta")" == "local" ]]
  [[ "$(jq --raw-output '.destination' "$meta")" == "$BATS_TMP_DIR/work" ]]
  [[ "$(jq --raw-output '.title' "$meta")" == "file.bin" ]]
  [[ "$(jq '.bytesTotal' "$meta")" == "5" ]]
}

@test "freezes state done and the byte count after a successful run" {
  run_dl "https://example.com/file.bin"

  local meta="$(meta_file)"
  [[ "$(jq --raw-output '.state' "$meta")" == "done" ]]
  [[ "$(jq '.bytesDone' "$meta")" == "5" ]]
  [[ "$(jq '.percent' "$meta")" == "100" ]]
}

@test "freezes state failed and the exit code after a failing run" {
  wget() {
    [[ " $* " == *" --spider "* ]] && return 0
    return 8
  }
  bats_mock wget

  run_dl "https://example.com/file.bin"
  [[ "$status" -eq 8 ]]

  local meta="$(meta_file)"
  [[ "$(jq --raw-output '.state' "$meta")" == "failed" ]]
  [[ "$(cat "$(dirname "$meta")/exit-code.txt")" == "8" ]]
}

@test "never puts the query string of the URL in the title" {
  run_dl "'https://example.com/file.bin?token=secret123'"

  local meta="$(meta_file)"
  [[ "$(jq --raw-output '.title' "$meta")" == "file.bin" ]]
  [[ -f "$BATS_TMP_DIR/work/file.bin" ]]
}

@test "resumes a partial file with --continue" {
  wget() {
    echo "$*" >>"$BATS_TMP_DIR/wget-calls"
    return 0
  }
  bats_mock wget
  bats_mock_env BATS_TMP_DIR "$BATS_TMP_DIR"

  run_dl "https://example.com/file.bin"
  grep --quiet -- "--continue" "$BATS_TMP_DIR/wget-calls"
}

@test "fails with a message on a URL with no scheme" {
  run_dl "example.com/file.bin"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"example.com/file.bin"* ]]
  [[ ! -d "$BATS_TMP_DIR/state/dl" ]]
}

# Writes the given lines to a list file, and mocks wget and scribd-pdf-download
# to log the URL of each call. A wget URL containing "bad" fails.
setup_batch() {
  printf '%s\n' "$@" >"$BATS_TMP_DIR/list.txt"
  bats_mock_env BATS_TMP_DIR "$BATS_TMP_DIR"

  wget() {
    local url="" arg
    for arg in "$@"; do url="$arg"; done
    [[ " $* " == *" --spider "* ]] && return 0
    echo "wget $url" >>"$BATS_TMP_DIR/calls"
    [[ "$url" == *bad* ]] && return 8
    local name="${url%%\?*}"
    printf 'hello' >"${name##*/}"
  }
  bats_mock wget

  scribd-pdf-download() { echo "scribd $1" >>"$BATS_TMP_DIR/calls"; }
  bats_mock scribd-pdf-download
}

@test "downloads each URL of a list file, in order" {
  setup_batch \
    "https://example.com/a.bin" \
    "https://example.com/b.bin" \
    "https://example.com/c.bin"

  run_dl "--list '$BATS_TMP_DIR/list.txt'"
  [[ "$status" -eq 0 ]]
  [[ "$(cat "$BATS_TMP_DIR/calls")" == "wget https://example.com/a.bin
wget https://example.com/b.bin
wget https://example.com/c.bin" ]]
  [[ -f "$BATS_TMP_DIR/work/c.bin" ]]
}

@test "ignores empty lines and comment lines" {
  setup_batch \
    "# my downloads" \
    "" \
    "https://example.com/a.bin" \
    "   " \
    "  # https://example.com/skipped.bin" \
    "https://example.com/b.bin"

  run_dl "--list '$BATS_TMP_DIR/list.txt'"
  [[ "$status" -eq 0 ]]
  [[ "$(wc --lines <"$BATS_TMP_DIR/calls")" == "2" ]]
  [[ ! -f "$BATS_TMP_DIR/work/skipped.bin" ]]
}

@test "routes each URL to its own engine in a mixed list" {
  setup_batch \
    "https://example.com/a.bin" \
    "https://www.scribd.com/document/123/Title" \
    "https://example.com/b.bin"

  run_dl "--list '$BATS_TMP_DIR/list.txt'"
  [[ "$status" -eq 0 ]]
  [[ "$(cat "$BATS_TMP_DIR/calls")" == "wget https://example.com/a.bin
scribd https://www.scribd.com/document/123/Title
wget https://example.com/b.bin" ]]
}

@test "continues after a failing URL and exits non-zero at the end" {
  setup_batch \
    "https://example.com/a.bin" \
    "https://example.com/bad.bin" \
    "https://example.com/c.bin"

  run_dl "--list '$BATS_TMP_DIR/list.txt'"
  [[ "$status" -ne 0 ]]
  [[ -f "$BATS_TMP_DIR/work/a.bin" ]]
  [[ -f "$BATS_TMP_DIR/work/c.bin" ]]
  [[ "$output" == *"https://example.com/bad.bin"* ]]
}

@test "stores index and Batch size in each meta.json" {
  setup_batch \
    "https://example.com/a.bin" \
    "https://example.com/b.bin"

  run_dl "--list '$BATS_TMP_DIR/list.txt'"

  local summary="$(jq --slurp --raw-output \
    'sort_by(.batchIndex) | map("\(.source) \(.batchIndex)/\(.batchSize)") | .[]' \
    "$BATS_TMP_DIR"/state/dl/*/meta.json)"
  [[ "$summary" == "https://example.com/a.bin 1/2
https://example.com/b.bin 2/2" ]]
}

@test "stores no Batch fields for a single Download" {
  run_dl "https://example.com/file.bin"

  local meta="$(meta_file)"
  [[ "$(jq '.batchIndex' "$meta")" == "null" ]]
  [[ "$(jq '.batchSize' "$meta")" == "null" ]]
}

@test "fails with a message when the list file does not exist" {
  run_dl "--list '$BATS_TMP_DIR/missing.txt'"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"missing.txt"* ]]
  [[ ! -d "$BATS_TMP_DIR/state/dl" ]]
}

@test "downloads every URL of an existing file given as argument, in order" {
  setup_batch \
    "https://example.com/a.bin" \
    "https://example.com/b.bin"

  run_dl "'$BATS_TMP_DIR/list.txt'"
  [[ "$status" -eq 0 ]]
  [[ "$(cat "$BATS_TMP_DIR/calls")" == "wget https://example.com/a.bin
wget https://example.com/b.bin" ]]
}

@test "ignores empty lines and comments in a file given as argument" {
  setup_batch \
    "# my downloads" \
    "" \
    "https://example.com/a.bin" \
    "  # https://example.com/skipped.bin"

  run_dl "'$BATS_TMP_DIR/list.txt'"
  [[ "$status" -eq 0 ]]
  [[ "$(wc --lines <"$BATS_TMP_DIR/calls")" == "1" ]]
}

@test "exits non-zero when a URL of a file given as argument fails" {
  setup_batch \
    "https://example.com/a.bin" \
    "https://example.com/bad.bin"

  run_dl "'$BATS_TMP_DIR/list.txt'"
  [[ "$status" -ne 0 ]]
  [[ -f "$BATS_TMP_DIR/work/a.bin" ]]
  [[ "$output" == *"https://example.com/bad.bin"* ]]
}

@test "treats an argument that is not a file as a URL" {
  setup_batch "https://example.com/a.bin"

  run_dl "https://example.com/other.bin"
  [[ "$status" -eq 0 ]]
  [[ "$(cat "$BATS_TMP_DIR/calls")" == "wget https://example.com/other.bin" ]]
}

@test "fails on an argument that is neither a file nor an http(s) URL" {
  run_dl "'$BATS_TMP_DIR/missing.txt'"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"missing.txt"* ]]
  [[ ! -d "$BATS_TMP_DIR/state/dl" ]]
}

@test "hides the query string of a failed URL in the output" {
  setup_batch \
    "https://example.com/bad.bin?token=secret123" \
    "example.com/file.bin?token=secret456"

  run_dl "--list '$BATS_TMP_DIR/list.txt'"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"https://example.com/bad.bin"* ]]
  [[ "$output" != *"secret123"* ]]
  [[ "$output" != *"secret456"* ]]
}

# Installs a fake wget and setsid executable in the PATH, because the detached
# process runs in plain sh, where the zsh function mocks do not exist.
# The fake wget waits for the "release" file, then writes 5 bytes named after the URL.
setup_detach() {
  mkdir -p "$BATS_TMP_DIR/bin"
  cat >"$BATS_TMP_DIR/bin/wget" <<'SCRIPT'
#!/bin/sh
for url; do :; done
echo "wget $url" >>"$BATS_TMP_DIR/calls"
echo "fetching $url"
attempts=0
while [ ! -f "$BATS_TMP_DIR/release" ] && [ "$attempts" -lt 50 ]; do
  attempts=$((attempts + 1))
  sleep 0.1
done
printf 'hello' >"${url##*/}"
SCRIPT
  cat >"$BATS_TMP_DIR/bin/setsid" <<'SCRIPT'
#!/bin/sh
echo "setsid $*" >>"$BATS_TMP_DIR/setsid-calls"
exec "$@"
SCRIPT
  chmod +x "$BATS_TMP_DIR/bin/wget" "$BATS_TMP_DIR/bin/setsid"
  bats_mock_env BATS_TMP_DIR "$BATS_TMP_DIR"
  bats_mock_env PATH "$BATS_TMP_DIR/bin:$PATH"
}

@test "--detach returns at once and prints the id" {
  setup_detach

  run_dl "--detach https://example.com/file.bin"
  [[ "$status" -eq 0 ]]
  [[ "$output" =~ ^[0-9]{8}-[0-9]{4}-[0-9a-f]{3}$ ]]

  # The download is still running
  local folder="$BATS_TMP_DIR/state/dl/$output"
  [[ -f "$folder/meta.json" ]]
  [[ ! -f "$folder/exit-code.txt" ]]
  [[ "$(jq --raw-output '.state' "$folder/meta.json")" == "running" ]]
  touch "$BATS_TMP_DIR/release"
}

@test "--detach starts the engine with setsid" {
  setup_detach
  touch "$BATS_TMP_DIR/release"

  run_dl "--detach https://example.com/file.bin"
  bats_wait_for_file "$BATS_TMP_DIR/state/dl/$output/exit-code.txt"
  grep --quiet "^setsid sh" "$BATS_TMP_DIR/setsid-calls"
}

@test "--detach writes the pid of the process to meta.json" {
  setup_detach

  run_dl "--detach https://example.com/file.bin"
  local pid="$(jq '.pid' "$BATS_TMP_DIR/state/dl/$output/meta.json")"
  [[ "$pid" =~ ^[0-9]+$ ]]
  [[ "$pid" != "$$" ]]
  tr '\0' ' ' <"/proc/$pid/cmdline" | grep --quiet "https://example.com/file.bin"
  touch "$BATS_TMP_DIR/release"
}

@test "--detach writes output.log and exit-code.txt when the process ends" {
  setup_detach
  touch "$BATS_TMP_DIR/release"

  run_dl "--detach https://example.com/file.bin"
  local folder="$BATS_TMP_DIR/state/dl/$output"
  bats_wait_for_file "$folder/exit-code.txt"
  sleep 0.2
  [[ "$(cat "$folder/exit-code.txt")" == "0" ]]
  [[ "$(cat "$folder/output.log")" == "fetching https://example.com/file.bin" ]]
  [[ "$(cat "$BATS_TMP_DIR/work/file.bin")" == "hello" ]]
}

@test "--detach downloads a Batch in order, in one process" {
  setup_detach
  printf '%s\n' "https://example.com/a.bin" "https://example.com/b.bin" "https://example.com/c.bin" \
    >"$BATS_TMP_DIR/list.txt"

  run_dl "--detach --list '$BATS_TMP_DIR/list.txt'"
  [[ "$status" -eq 0 ]]
  local ids
  mapfile -t ids < <(ls "$BATS_TMP_DIR/state/dl")
  [[ "${#ids[@]}" -eq 3 ]]

  touch "$BATS_TMP_DIR/release"
  local id
  for id in "${ids[@]}"; do
    bats_wait_for_file "$BATS_TMP_DIR/state/dl/$id/exit-code.txt"
  done
  [[ "$(cat "$BATS_TMP_DIR/calls")" == "wget https://example.com/a.bin
wget https://example.com/b.bin
wget https://example.com/c.bin" ]]

  # Every Download of the Batch has the same pid
  local pids="$(jq '.pid' "$BATS_TMP_DIR"/state/dl/*/meta.json | sort --unique | wc --lines)"
  [[ "$pids" == "1" ]]
}

@test "--detach fails on an unsupported URL, and starts nothing" {
  setup_detach

  run_dl "--detach example.com/file.bin"
  [[ "$status" -ne 0 ]]
  [[ ! -f "$BATS_TMP_DIR/setsid-calls" ]]
}
