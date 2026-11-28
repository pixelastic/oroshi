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
