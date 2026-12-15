bats_load_library 'helper'

# Copy the orchestrator next to a fake `fake` service in a temp __lib folder.
# The fake raw script prints "text:<file name>", and logs each call.
setup() {
  bats_tmp_dir
  LIB_FOLDER="$BATS_TMP_DIR/__lib"
  mkdir --parents "$LIB_FOLDER/fake"
  cp \
    "$OROSHI_ROOT/tools/term/zsh/config/functions/autoload/mic2txt/__lib/wav2txt-orchestrator" \
    "$LIB_FOLDER/wav2txt-orchestrator"
  printf '#!/bin/sh\necho "$1" >> "%s/raw-calls"\necho "text:$(basename "$1")"\n' \
    "$BATS_TMP_DIR" >"$LIB_FOLDER/fake/wav2txt-raw"
  chmod +x "$LIB_FOLDER/fake/wav2txt-raw"
  echo '{ "maxFileSize": "1K" }' >"$LIB_FOLDER/fake/config.json"
  RECORDING="$BATS_TMP_DIR/recording.wav"
}

@test "prints the raw script text when the file is under the limit" {
  truncate --size 100 "$RECORDING"

  bats_run_zsh "'$LIB_FOLDER/wav2txt-orchestrator' --service fake '$RECORDING'"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "text:recording.wav" ]]
}

@test "does not call audio-split when the file is under the limit" {
  truncate --size 100 "$RECORDING"
  audio-split() { echo "called" >"$BATS_TMP_DIR/split-called"; }
  bats_mock audio-split

  bats_run_zsh "'$LIB_FOLDER/wav2txt-orchestrator' --service fake '$RECORDING'"
  [[ "$status" -eq 0 ]]
  [[ ! -f "$BATS_TMP_DIR/split-called" ]]
}

@test "prints the raw script text when config.json has no maxFileSize" {
  echo '{}' >"$LIB_FOLDER/fake/config.json"
  truncate --size 100000 "$RECORDING"
  audio-split() { echo "called" >"$BATS_TMP_DIR/split-called"; }
  bats_mock audio-split

  bats_run_zsh "'$LIB_FOLDER/wav2txt-orchestrator' --service fake '$RECORDING'"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "text:recording.wav" ]]
  [[ ! -f "$BATS_TMP_DIR/split-called" ]]
}

@test "splits, transcribes each chunk in order and joins with one space when over the limit" {
  truncate --size 100000 "$RECORDING"
  audio-split() {
    echo "$@" >"$BATS_TMP_DIR/split-args"
    touch "$BATS_TMP_DIR/part1.wav" "$BATS_TMP_DIR/part2.wav"
    echo "$BATS_TMP_DIR/part1.wav"
    echo "$BATS_TMP_DIR/part2.wav"
  }
  bats_mock audio-split

  bats_run_zsh "'$LIB_FOLDER/wav2txt-orchestrator' --service fake '$RECORDING'"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "text:part1.wav text:part2.wav" ]]
  [[ "$(cat "$BATS_TMP_DIR/split-args")" == "--max-size 1K $RECORDING" ]]
  [[ "$(sed -n 1p "$BATS_TMP_DIR/raw-calls")" == "$BATS_TMP_DIR/part1.wav" ]]
  [[ "$(sed -n 2p "$BATS_TMP_DIR/raw-calls")" == "$BATS_TMP_DIR/part2.wav" ]]
}

@test "removes every chunk after transcription" {
  truncate --size 100000 "$RECORDING"
  audio-split() {
    touch "$BATS_TMP_DIR/part1.wav" "$BATS_TMP_DIR/part2.wav"
    echo "$BATS_TMP_DIR/part1.wav"
    echo "$BATS_TMP_DIR/part2.wav"
  }
  bats_mock audio-split

  bats_run_zsh "'$LIB_FOLDER/wav2txt-orchestrator' --service fake '$RECORDING'"
  [[ "$status" -eq 0 ]]
  [[ ! -f "$BATS_TMP_DIR/part1.wav" ]]
  [[ ! -f "$BATS_TMP_DIR/part2.wav" ]]
}

@test "fails with a message when the service folder does not exist" {
  truncate --size 100 "$RECORDING"

  bats_run_zsh "'$LIB_FOLDER/wav2txt-orchestrator' --service nope '$RECORDING'"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"Unknown service nope"* ]]
}

@test "fails with a message when --service is missing" {
  truncate --size 100 "$RECORDING"

  bats_run_zsh "'$LIB_FOLDER/wav2txt-orchestrator' '$RECORDING'"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"--service"* ]]
}

@test "splits a file above 70 MB for the together service" {
  local togetherFolder="$OROSHI_ROOT/tools/term/zsh/config/functions/autoload/mic2txt/__lib/together"
  cp --recursive "$togetherFolder" "$LIB_FOLDER/together"
  truncate --size 71M "$RECORDING"
  secret-read() { printf "stored-key"; }
  curl() { echo '{"text":"bonjour"}'; }
  audio-split() {
    echo "$@" >"$BATS_TMP_DIR/split-args"
    touch "$BATS_TMP_DIR/part1.wav" "$BATS_TMP_DIR/part2.wav"
    echo "$BATS_TMP_DIR/part1.wav"
    echo "$BATS_TMP_DIR/part2.wav"
  }
  bats_mock secret-read curl audio-split

  bats_run_zsh "'$LIB_FOLDER/wav2txt-orchestrator' --service together '$RECORDING'"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "bonjour bonjour" ]]
  [[ "$(cat "$BATS_TMP_DIR/split-args")" == "--max-size 70M $RECORDING" ]]
}

@test "returns the transcript in one call for a file under 70 MB for the together service" {
  local togetherFolder="$OROSHI_ROOT/tools/term/zsh/config/functions/autoload/mic2txt/__lib/together"
  cp --recursive "$togetherFolder" "$LIB_FOLDER/together"
  truncate --size 1M "$RECORDING"
  secret-read() { printf "stored-key"; }
  curl() { echo '{"text":"bonjour le monde"}'; }
  audio-split() { echo "called" >"$BATS_TMP_DIR/split-called"; }
  bats_mock secret-read curl audio-split

  bats_run_zsh "'$LIB_FOLDER/wav2txt-orchestrator' --service together '$RECORDING'"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "bonjour le monde" ]]
  [[ ! -f "$BATS_TMP_DIR/split-called" ]]
}
