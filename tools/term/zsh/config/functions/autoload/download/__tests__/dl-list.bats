bats_load_library 'helper'

setup() {
  bats_tmp_dir
  bats_mock_env OROSHI_FOLDER_STATE "$BATS_TMP_DIR/state"
  bats_disable_worktree_aware
  sourcePrefix="source '${OROSHI_ROOT}/tools/term/zsh/config/functions/autoload/download/__lib/meta.zsh'"
  iconPrefix="source '${OROSHI_ROOT}/tools/term/zsh/config/functions/autoload/download/__lib/icon.zsh'"
}

@test "prints nothing, and exits 0, when no Download exists" {
  bats_run_zsh "dl-list"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "" ]]
}

@test "shows the title, progress and no destination, state word or Engine name of a Download" {
  bats_run_zsh "$sourcePrefix && dl-meta-create \
    --id 20260101-0930-aaa \
    --title file.bin \
    --source 'https://example.com/file.bin' \
    --engine wget \
    --host local \
    --destination /tmp/work \
    --total 2048 \
    --pid 999999 \
    && dl-meta-freeze 20260101-0930-aaa done 2048"

  bats_run_zsh "dl-list"
  local stripped="$(bats_strip_ansi "$output")"
  [[ "$status" -eq 0 ]]
  [[ "$stripped" == *"file.bin"* ]]
  [[ "$stripped" == *"2.0K/2.0K"* ]]
  [[ "$stripped" == *"100%"* ]]
  [[ "$stripped" != *"/tmp/work"* ]]
  [[ "$stripped" != *"done"* ]]
  [[ "$stripped" != *"wget"* ]]
}

@test "shows the state icon and the Engine icon of a Download" {
  bats_run_zsh "$sourcePrefix && dl-meta-create \
    --id 20260101-0930-aaa \
    --title file.bin \
    --source 'https://example.com/file.bin' \
    --engine wget \
    --host local \
    --destination /tmp/work \
    --total 100 \
    --pid 999999 \
    && dl-meta-freeze 20260101-0930-aaa done 100"

  bats_run_zsh "dl-list"
  local listOutput="$output"
  bats_run_zsh "$iconPrefix && echo \"\$(dl-icon-state done)▮\$(dl-icon-engine wget)\""
  local stateIcon="${output%%▮*}"
  local engineIcon="${output##*▮}"
  [[ "$listOutput" == *"$stateIcon"* ]]
  [[ "$listOutput" == *"$engineIcon"* ]]
}

@test "shows no Host name for a local Download" {
  bats_run_zsh "$sourcePrefix && dl-meta-create \
    --id 20260101-0930-aaa \
    --title file.bin \
    --source 'https://example.com/file.bin' \
    --engine wget \
    --host local \
    --destination /tmp/work \
    --total 100 \
    --pid 999999"

  bats_run_zsh "dl-list"
  local stripped="$(bats_strip_ansi "$output")"
  [[ "$stripped" != *"local"* ]]
}

@test "shows the Host name for a remote Download" {
  bats_run_zsh "$sourcePrefix && dl-meta-create \
    --id 20260101-0930-aaa \
    --title file.bin \
    --source 'https://example.com/file.bin' \
    --engine wget \
    --host hylea \
    --destination /volume2/media/dir \
    --total 100 \
    --pid 999999 \
    && dl-meta-freeze 20260101-0930-aaa done 100"

  bats_run_zsh "dl-list"
  local stripped="$(bats_strip_ansi "$output")"
  [[ "$stripped" == *"hylea"* ]]
  [[ "$stripped" != *"/volume2/media/dir"* ]]
}

@test "shows the Engine name when the Engine has no icon" {
  bats_run_zsh "$sourcePrefix && dl-meta-create \
    --id 20260101-0930-aaa \
    --title file.bin \
    --source 'https://example.com/file.bin' \
    --engine mystery \
    --host local \
    --destination /tmp/work \
    --total 100 \
    --pid 999999 \
    && dl-meta-freeze 20260101-0930-aaa done 100"

  bats_run_zsh "dl-list"
  local stripped="$(bats_strip_ansi "$output")"
  [[ "$stripped" == *"mystery"* ]]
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

@test "shows no state word for a cancelled Download" {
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
  [[ "$stripped" != *"cancelled"* ]]
}
