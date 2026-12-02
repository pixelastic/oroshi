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
  bats_run_zsh "$sourcePrefix && __dlMetaCreate \
    --id 20260101-0930-aaa \
    --title file.bin \
    --source 'https://example.com/file.bin' \
    --engine wget \
    --host local \
    --destination /tmp/work \
    --total 2048 \
    --pid 999999 \
    && __dlMetaFreeze 20260101-0930-aaa done 2048"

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
  bats_run_zsh "$sourcePrefix && __dlMetaCreate \
    --id 20260101-0930-aaa \
    --title file.bin \
    --source 'https://example.com/file.bin' \
    --engine wget \
    --host local \
    --destination /tmp/work \
    --total 100 \
    --pid 999999 \
    && __dlMetaFreeze 20260101-0930-aaa done 100"

  bats_run_zsh "dl-list"
  local listOutput="$output"
  bats_run_zsh "$iconPrefix && echo \"\$(__dlIconState done)▮\$(__dlIconEngine wget)\""
  local stateIcon="${output%%▮*}"
  local engineIcon="${output##*▮}"
  [[ "$listOutput" == *"$stateIcon"* ]]
  [[ "$listOutput" == *"$engineIcon"* ]]
}

@test "shows no Host name for a local Download" {
  bats_run_zsh "$sourcePrefix && __dlMetaCreate \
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
  bats_run_zsh "$sourcePrefix && __dlMetaCreate \
    --id 20260101-0930-aaa \
    --title file.bin \
    --source 'https://example.com/file.bin' \
    --engine wget \
    --host hylea \
    --destination /volume2/media/dir \
    --total 100 \
    --pid 999999 \
    && __dlMetaFreeze 20260101-0930-aaa done 100"

  bats_run_zsh "dl-list"
  local stripped="$(bats_strip_ansi "$output")"
  [[ "$stripped" == *"hylea"* ]]
  [[ "$stripped" != *"/volume2/media/dir"* ]]
}

@test "shows the Engine name when the Engine has no icon" {
  bats_run_zsh "$sourcePrefix && __dlMetaCreate \
    --id 20260101-0930-aaa \
    --title file.bin \
    --source 'https://example.com/file.bin' \
    --engine mystery \
    --host local \
    --destination /tmp/work \
    --total 100 \
    --pid 999999 \
    && __dlMetaFreeze 20260101-0930-aaa done 100"

  bats_run_zsh "dl-list"
  local stripped="$(bats_strip_ansi "$output")"
  [[ "$stripped" == *"mystery"* ]]
}

@test "output contains no query string of the URL" {
  bats_run_zsh "$sourcePrefix && __dlMetaCreate \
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
  bats_run_zsh "$sourcePrefix && __dlMetaCreate \
    --id 20260101-0930-aaa \
    --title file.bin \
    --source 'https://example.com/file.bin' \
    --engine wget \
    --host local \
    --destination /tmp/work \
    --total 100 \
    --pid 999999 \
    && __dlMetaFreeze 20260101-0930-aaa cancelled 40"

  bats_run_zsh "dl-list"
  local stripped="$(bats_strip_ansi "$output")"
  [[ "$stripped" != *"cancelled"* ]]
}

# Create a Download in the given state. A running Download has no pid, so it has not started yet
create_download() {
  local id="$1"
  local title="$2"
  local state="$3"
  local createState="running"
  [[ "$state" == "queued" ]] && createState="queued"
  bats_run_zsh "$sourcePrefix && __dlMetaCreate \
    --id $id \
    --title $title \
    --source 'https://example.com/$title' \
    --engine wget \
    --host local \
    --destination /tmp/work \
    --state $createState \
    --total 100"
  [[ "$state" == "unreachable" ]] && bats_run_zsh "$sourcePrefix && __dlMetaSetUnreachable $id"
  [[ "$state" != "running" && "$state" != "queued" && "$state" != "unreachable" ]] && bats_run_zsh "$sourcePrefix && __dlMetaFreeze $id $state 100"
  return 0
}

@test "--clear removes the finished Downloads and keeps the running and unreachable ones" {
  create_download 20260101-0930-aaa done.bin 'done'
  create_download 20260101-0930-bbb failed.bin failed
  create_download 20260101-0930-ccc ended.bin ended
  create_download 20260101-0930-ddd cancelled.bin cancelled
  create_download 20260101-0930-eee running.bin running
  create_download 20260101-0930-fff unreachable.bin unreachable

  bats_run_zsh "dl-list --clear"
  [[ "$status" -eq 0 ]]
  [[ ! -e "$BATS_TMP_DIR/state/dl/20260101-0930-aaa" ]]
  [[ ! -e "$BATS_TMP_DIR/state/dl/20260101-0930-bbb" ]]
  [[ ! -e "$BATS_TMP_DIR/state/dl/20260101-0930-ccc" ]]
  [[ ! -e "$BATS_TMP_DIR/state/dl/20260101-0930-ddd" ]]
  [[ -f "$BATS_TMP_DIR/state/dl/20260101-0930-eee/meta.json" ]]
  [[ -f "$BATS_TMP_DIR/state/dl/20260101-0930-fff/meta.json" ]]
}

@test "--clear prints only the remaining Downloads" {
  create_download 20260101-0930-aaa done.bin 'done'
  create_download 20260101-0930-eee running.bin running

  bats_run_zsh "dl-list --clear"
  local stripped="$(bats_strip_ansi "$output")"
  [[ "$status" -eq 0 ]]
  [[ "$stripped" == *"running.bin"* ]]
  [[ "$stripped" != *"done.bin"* ]]
}

@test "--clear prints nothing, and exits 0, when no Download remains" {
  create_download 20260101-0930-aaa done.bin 'done'

  bats_run_zsh "dl-list --clear"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "" ]]
}

@test "--clear exits 0 when the history is already empty" {
  bats_run_zsh "dl-list --clear"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "" ]]
}

@test "--clear keeps the queued Downloads" {
  create_download 20260101-0930-aaa done.bin 'done'
  create_download 20260101-0930-bbb waiting.bin queued

  bats_run_zsh "dl-list --clear"
  [[ "$status" -eq 0 ]]
  [[ ! -e "$BATS_TMP_DIR/state/dl/20260101-0930-aaa" ]]
  [[ -f "$BATS_TMP_DIR/state/dl/20260101-0930-bbb/meta.json" ]]
}

@test "shows a queued Download with the queued icon and no state word" {
  create_download 20260101-0930-aaa waiting.bin queued

  bats_run_zsh "dl-list"
  local listOutput="$output"
  bats_run_zsh "$iconPrefix && __dlIconState queued"
  [[ "$listOutput" == *"$output"* ]]
  [[ "$(bats_strip_ansi "$listOutput")" != *"queued"* ]]
}
