bats_load_library 'helper'

setup() {
  bats_tmp_dir
  bats_mock_env OROSHI_FOLDER_STATE "$BATS_TMP_DIR/state"
  bats_disable_worktree_aware
  libFolder="${OROSHI_ROOT}/tools/term/zsh/config/functions/autoload/download/__lib"
  metaPrefix="source '$libFolder/meta.zsh'"
  sourcePrefix="$metaPrefix && source '$libFolder/history.zsh'"
}

# Create a Download in the given state. A running Download has no pid, so it has not started yet
create_download() {
  local id="$1"
  local state="$2"
  bats_run_zsh "$metaPrefix && dl-meta-create \
    --id $id \
    --title file.bin \
    --source 'https://example.com/file.bin' \
    --engine wget \
    --host local \
    --destination /tmp/work \
    --total 100"
  [[ "$state" == "unreachable" ]] && bats_run_zsh "$metaPrefix && dl-meta-set-unreachable $id"
  [[ "$state" != "running" && "$state" != "unreachable" ]] && bats_run_zsh "$metaPrefix && dl-meta-freeze $id $state 100"
  return 0
}

@test "removes the folder of a done, failed, ended and cancelled Download" {
  create_download 20260101-0930-aaa 'done'
  create_download 20260101-0930-bbb failed
  create_download 20260101-0930-ccc ended
  create_download 20260101-0930-ddd cancelled

  bats_run_zsh "$sourcePrefix && dl-history-clear"
  [[ "$status" -eq 0 ]]
  [[ ! -e "$BATS_TMP_DIR/state/dl/20260101-0930-aaa" ]]
  [[ ! -e "$BATS_TMP_DIR/state/dl/20260101-0930-bbb" ]]
  [[ ! -e "$BATS_TMP_DIR/state/dl/20260101-0930-ccc" ]]
  [[ ! -e "$BATS_TMP_DIR/state/dl/20260101-0930-ddd" ]]
}

@test "keeps the folder of a running Download" {
  create_download 20260101-0930-aaa running

  bats_run_zsh "$sourcePrefix && dl-history-clear"
  [[ "$status" -eq 0 ]]
  [[ -f "$BATS_TMP_DIR/state/dl/20260101-0930-aaa/meta.json" ]]
}

@test "keeps the folder of an unreachable Download" {
  create_download 20260101-0930-aaa unreachable

  bats_run_zsh "$sourcePrefix && dl-history-clear"
  [[ "$status" -eq 0 ]]
  [[ -f "$BATS_TMP_DIR/state/dl/20260101-0930-aaa/meta.json" ]]
}

@test "exits 0 when the history is already empty" {
  bats_run_zsh "$sourcePrefix && dl-history-clear"
  [[ "$status" -eq 0 ]]
}
