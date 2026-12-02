bats_load_library 'helper'

setup() {
  bats_tmp_dir
  bats_mock_env OROSHI_FOLDER_STATE "$BATS_TMP_DIR/state"
  sourcePrefix="source '${OROSHI_ROOT}/tools/term/zsh/config/functions/autoload/download/__lib/meta.zsh'"
}

create_download() {
  bats_run_zsh "$sourcePrefix && __dlMetaCreate \
    --id 20260101-0930-abc \
    --title file.bin \
    --source https://example.com/file.bin \
    --engine wget \
    --host local \
    --destination /tmp/work \
    --total '$1' \
    --pid 4242"
}

@test "creates an id made of the date, the minute and 3 hexadecimal characters" {
  bats_run_zsh "$sourcePrefix && __dlMetaNewId"
  [[ "$status" -eq 0 ]]
  [[ "$output" =~ ^[0-9]{8}-[0-9]{4}-[0-9a-f]{3}$ ]]
}

@test "creates a new id at once when Downloads of the same minute exist" {
  local start=$SECONDS
  bats_run_zsh "$sourcePrefix && for ignored in 1 2 3 4 5 6; do id=\$(__dlMetaNewId) && mkdir -p \"\$(__dlMetaFolder \$id)\" && echo \$id; done"
  [[ "$status" -eq 0 ]]
  [[ "$(echo "$output" | sort --unique | wc --lines)" == "6" ]]
  # Waiting for the next minute is the bug
  (( SECONDS - start < 10 ))
}

@test "writes the static fields of a Download" {
  create_download 100
  [[ "$status" -eq 0 ]]

  local meta="$BATS_TMP_DIR/state/dl/20260101-0930-abc/meta.json"
  [[ "$(jq --raw-output '.id' "$meta")" == "20260101-0930-abc" ]]
  [[ "$(jq --raw-output '.title' "$meta")" == "file.bin" ]]
  [[ "$(jq --raw-output '.source' "$meta")" == "https://example.com/file.bin" ]]
  [[ "$(jq --raw-output '.engine' "$meta")" == "wget" ]]
  [[ "$(jq --raw-output '.host' "$meta")" == "local" ]]
  [[ "$(jq --raw-output '.destination' "$meta")" == "/tmp/work" ]]
  [[ "$(jq --raw-output '.state' "$meta")" == "running" ]]
  [[ "$(jq '.bytesTotal' "$meta")" == "100" ]]
  [[ "$(jq '.pid' "$meta")" == "4242" ]]
}

@test "stores an unknown total as null" {
  create_download ""
  [[ "$(jq '.bytesTotal' "$BATS_TMP_DIR/state/dl/20260101-0930-abc/meta.json")" == "null" ]]
}

@test "freezes the final state, the bytes and the percent" {
  create_download 200
  bats_run_zsh "$sourcePrefix && __dlMetaFreeze 20260101-0930-abc failed 50"
  [[ "$status" -eq 0 ]]

  local meta="$BATS_TMP_DIR/state/dl/20260101-0930-abc/meta.json"
  [[ "$(jq --raw-output '.state' "$meta")" == "failed" ]]
  [[ "$(jq '.bytesDone' "$meta")" == "50" ]]
  [[ "$(jq '.percent' "$meta")" == "25" ]]
  [[ "$(jq '.pid' "$meta")" == "null" ]]
}

@test "sets the progress of a running Download and keeps it running" {
  create_download 200
  bats_run_zsh "$sourcePrefix && __dlMetaSetProgress 20260101-0930-abc 50"
  [[ "$status" -eq 0 ]]

  local meta="$BATS_TMP_DIR/state/dl/20260101-0930-abc/meta.json"
  [[ "$(jq --raw-output '.state' "$meta")" == "running" ]]
  [[ "$(jq '.bytesDone' "$meta")" == "50" ]]
  [[ "$(jq '.percent' "$meta")" == "25" ]]
  [[ "$(jq '.pid' "$meta")" == "4242" ]]
}

@test "sets an unknown percent when the total is unknown" {
  create_download ""
  bats_run_zsh "$sourcePrefix && __dlMetaSetProgress 20260101-0930-abc 50"

  local meta="$BATS_TMP_DIR/state/dl/20260101-0930-abc/meta.json"
  [[ "$(jq '.bytesDone' "$meta")" == "50" ]]
  [[ "$(jq '.percent' "$meta")" == "null" ]]
}

@test "freezes a done Download at 100 percent even when the total is unknown" {
  create_download ""
  bats_run_zsh "$sourcePrefix && __dlMetaFreeze 20260101-0930-abc done 80"

  local meta="$BATS_TMP_DIR/state/dl/20260101-0930-abc/meta.json"
  [[ "$(jq --raw-output '.state' "$meta")" == "done" ]]
  [[ "$(jq '.percent' "$meta")" == "100" ]]
}

@test "writes the index and the size of the Batch when given" {
  bats_run_zsh "$sourcePrefix && __dlMetaCreate \
    --id 20260101-0930-abc \
    --title file.bin \
    --source https://example.com/file.bin \
    --engine wget \
    --host local \
    --destination /tmp/work \
    --total '' \
    --pid 4242 \
    --batch-index 2 \
    --batch-size 5"
  [[ "$status" -eq 0 ]]

  local meta="$BATS_TMP_DIR/state/dl/20260101-0930-abc/meta.json"
  [[ "$(jq '.batchIndex' "$meta")" == "2" ]]
  [[ "$(jq '.batchSize' "$meta")" == "5" ]]
}

@test "writes the work folder when given, and null otherwise" {
  create_download 1024
  local meta="$BATS_TMP_DIR/state/dl/20260101-0930-abc/meta.json"
  [[ "$(jq '.workFolder' "$meta")" == "null" ]]

  bats_run_zsh "$sourcePrefix && __dlMetaCreate \
    --id 20260101-0930-def \
    --title file.bin \
    --source https://example.com/file.bin \
    --engine anyflip \
    --host local \
    --destination /mnt/sub \
    --work-folder /tmp/work/files \
    --total '' \
    --pid ''"
  [[ "$(jq --raw-output '.workFolder' "$BATS_TMP_DIR/state/dl/20260101-0930-def/meta.json")" == "/tmp/work/files" ]]
}

@test "creates a Download in the queued state when asked" {
  bats_run_zsh "$sourcePrefix && __dlMetaCreate \
    --id 20260101-0930-abc \
    --title file.bin \
    --source https://example.com/file.bin \
    --engine wget \
    --host local \
    --destination /tmp/work \
    --state queued"
  [[ "$status" -eq 0 ]]
  [[ "$(jq --raw-output '.state' "$BATS_TMP_DIR/state/dl/20260101-0930-abc/meta.json")" == "queued" ]]
}
