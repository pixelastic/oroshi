bats_load_library 'helper'

setup() {
  bats_tmp_dir
  rawScript="$OROSHI_ROOT/tools/term/zsh/config/functions/autoload/mic2txt/__lib/deepgram/wav2txt-raw"
  touch "$BATS_TMP_DIR/recording.wav"
}

@test "outputs the transcript from the JSON response" {
  secret-read() { printf "stored-key"; }
  curl() {
    echo '{"results":{"channels":[{"alternatives":[{"transcript":"bonjour le monde"}]}]}}'
  }
  bats_mock secret-read curl

  bats_run_zsh "'$rawScript' '$BATS_TMP_DIR/recording.wav'"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "bonjour le monde" ]]
}

@test "sends the DEEPGRAM_API_KEY_STT secret in the Token header" {
  secret-read() { [[ "$1" == DEEPGRAM_API_KEY_STT ]] && printf 'stored-key'; }
  curl() {
    printf "%s\n" "$@" > "$BATS_TMP_DIR/curl-args"
    echo "{}"
  }
  bats_mock secret-read curl

  bats_run_zsh "'$rawScript' '$BATS_TMP_DIR/recording.wav'"
  [[ "$(cat "$BATS_TMP_DIR/curl-args")" == *"Authorization: Token stored-key"* ]]
}

@test "sends model, language and the EU host" {
  secret-read() { printf 'stored-key'; }
  curl() {
    printf "%s\n" "$@" > "$BATS_TMP_DIR/curl-args"
    echo "{}"
  }
  bats_mock secret-read curl

  bats_run_zsh "'$rawScript' '$BATS_TMP_DIR/recording.wav'"
  [[ "$(cat "$BATS_TMP_DIR/curl-args")" == *"https://api.eu.deepgram.com/v1/listen?"* ]]
  [[ "$(cat "$BATS_TMP_DIR/curl-args")" == *"model=nova-3"* ]]
  [[ "$(cat "$BATS_TMP_DIR/curl-args")" == *"language=multi"* ]]
  [[ "$(cat "$BATS_TMP_DIR/curl-args")" == *"smart_format=true"* ]]
}

@test "sends the file as the raw body, not as a multipart form" {
  secret-read() { printf 'stored-key'; }
  curl() {
    printf "%s\n" "$@" > "$BATS_TMP_DIR/curl-args"
    echo "{}"
  }
  bats_mock secret-read curl

  bats_run_zsh "'$rawScript' '$BATS_TMP_DIR/recording.wav'"
  [[ "$(cat "$BATS_TMP_DIR/curl-args")" == *"--data-binary"* ]]
  [[ "$(cat "$BATS_TMP_DIR/curl-args")" == *"@$BATS_TMP_DIR/recording.wav"* ]]
  [[ "$(cat "$BATS_TMP_DIR/curl-args")" == *"Content-Type: audio/wav"* ]]
  [[ "$(cat "$BATS_TMP_DIR/curl-args")" != *"--form"* ]]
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
  [[ "$output" == *"Unknown secret DEEPGRAM_API_KEY_STT"* ]]
  [[ "$output" != *"should not be called"* ]]
}
