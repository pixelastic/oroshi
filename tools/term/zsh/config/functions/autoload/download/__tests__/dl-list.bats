bats_load_library 'helper'

setup() {
  bats_tmp_dir
  bats_mock_env OROSHI_FOLDER_STATE "$BATS_TMP_DIR/state"
  bats_disable_worktree_aware
  sourcePrefix="source '${OROSHI_ROOT}/tools/term/zsh/config/functions/autoload/download/__lib/meta.zsh'"
}

@test "prints nothing, and exits 0, when no Download exists" {
  bats_run_zsh "dl-list"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "" ]]
}

@test "prints the title, engine, host and state of each Download" {
  bats_run_zsh "$sourcePrefix && dl-meta-create \
    --id 20260101-0930-aaa \
    --title file.bin \
    --source 'https://example.com/file.bin' \
    --engine wget \
    --host local \
    --destination /tmp/work \
    --total 100 \
    --pid 999999 \
    && echo 0 >\$(dl-meta-folder 20260101-0930-aaa)/exit-code.txt"

  bats_run_zsh "dl-list"
  local stripped="$(bats_strip_ansi "$output")"
  [[ "$status" -eq 0 ]]
  [[ "$stripped" == *"file.bin"* ]]
  [[ "$stripped" == *"wget"* ]]
  [[ "$stripped" == *"local"* ]]
  [[ "$stripped" == *"done"* ]]
}

@test "output contains no query string of the URL" {
  bats_run_zsh "$sourcePrefix && dl-meta-create \
    --id 20260101-0930-aaa \
    --title file.bin \
    --source 'https://example.com/file.bin?oauth_token=secret' \
    --engine wget \
    --host local \
    --destination /tmp/work \
    --total 100 \
    --pid 999999"

  bats_run_zsh "dl-list"
  [[ "$status" -eq 0 ]]
  [[ "$output" != *"secret"* ]]
  [[ "$output" != *"oauth_token"* ]]
}

@test "shows a cancelled Download as cancelled" {
  bats_run_zsh "$sourcePrefix && dl-meta-create \
    --id 20260101-0930-aaa \
    --title file.bin \
    --source 'https://example.com/file.bin' \
    --engine wget \
    --host local \
    --destination /tmp/work \
    --total 100 \
    --pid 999999 \
    && dl-meta-freeze 20260101-0930-aaa cancelled 40"

  bats_run_zsh "dl-list"
  local stripped="$(bats_strip_ansi "$output")"
  [[ "$stripped" == *"cancelled"* ]]
}
