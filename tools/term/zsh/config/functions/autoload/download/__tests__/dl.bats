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
