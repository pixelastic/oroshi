bats_load_library 'helper'

setup() {
  bats_tmp_dir
  rawScript="$OROSHI_ROOT/tools/term/zsh/config/functions/autoload/mic2txt/__lib/together/wav2txt-raw"
  touch "$BATS_TMP_DIR/recording.wav"
}

@test "outputs the transcript from the JSON response" {
  secret-read() { printf "stored-key"; }
  curl() { echo '{"text":"bonjour le monde"}'; }
  bats_mock secret-read curl

  bats_run_zsh "'$rawScript' '$BATS_TMP_DIR/recording.wav'"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "bonjour le monde" ]]
}

@test "sends the TOGETHER_AI_API_KEY_STT secret as bearer key" {
  secret-read() { [[ "$1" == TOGETHER_AI_API_KEY_STT ]] && printf 'stored-key'; }
  curl() {
    printf "%s\n" "$@" > "$BATS_TMP_DIR/curl-args"
    echo "{}"
  }
  bats_mock secret-read curl

  bats_run_zsh "'$rawScript' '$BATS_TMP_DIR/recording.wav'"
  [[ "$(cat "$BATS_TMP_DIR/curl-args")" == *"Authorization: Bearer stored-key"* ]]
}

@test "sends the Together endpoint, model and language" {
  secret-read() { printf 'stored-key'; }
  curl() {
    printf "%s\n" "$@" > "$BATS_TMP_DIR/curl-args"
    echo "{}"
  }
  bats_mock secret-read curl

  bats_run_zsh "'$rawScript' '$BATS_TMP_DIR/recording.wav'"
  [[ "$(cat "$BATS_TMP_DIR/curl-args")" == *"https://api.together.ai/v1/audio/transcriptions"* ]]
  [[ "$(cat "$BATS_TMP_DIR/curl-args")" == *"model=openai/whisper-large-v3"* ]]
  [[ "$(cat "$BATS_TMP_DIR/curl-args")" == *"language=fr"* ]]
}

@test "sends the model field before the file field" {
  secret-read() { printf 'stored-key'; }
  curl() {
    printf "%s\n" "$@" > "$BATS_TMP_DIR/curl-args"
    echo "{}"
  }
  bats_mock secret-read curl

  bats_run_zsh "'$rawScript' '$BATS_TMP_DIR/recording.wav'"
  local args="$(cat "$BATS_TMP_DIR/curl-args")"
  local beforeModel="${args%%model=*}"
  local beforeFile="${args%%file=*}"
  [[ "$args" == *"model="* && "$args" == *"file="* ]]
  (( ${#beforeModel} < ${#beforeFile} ))
}

@test "fails with the message of secret-read when the secret is missing" {
  secret-read() {
    echo "Unknown secret $1, set it with: secret-write $1" >&2
    return 1
  }
  curl() { echo "should not be called"; }
  bats_mock secret-read curl

  bats_run_zsh "'$rawScript' '$BATS_TMP_DIR/recording.wav'"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"Unknown secret TOGETHER_AI_API_KEY_STT"* ]]
  [[ "$output" != *"should not be called"* ]]
}
