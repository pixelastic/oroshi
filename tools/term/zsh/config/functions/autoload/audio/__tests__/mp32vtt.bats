bats_load_library 'helper'

setup() {
  bats_tmp_dir
  touch "$BATS_TMP_DIR/talk.mp3"
  # Stub the secret store: only OPENAI_API_KEY_STT is stored
  secret-read() { [[ "$1" == OPENAI_API_KEY_STT ]] && printf 'stored-key'; }
  curl() {
    printf '%s\n' "$@" > "$BATS_TMP_DIR/curl_args.txt"
    echo "WEBVTT"
  }
  bats_mock secret-read curl
}

@test "writes the transcript next to the mp3" {
  bats_run_zsh "mp32vtt '$BATS_TMP_DIR/talk.mp3'"
  [[ "$status" -eq 0 ]]
  [[ "$(cat "$BATS_TMP_DIR/talk.vtt")" == "WEBVTT" ]]
}

@test "sends the OPENAI_API_KEY_STT secret as bearer key" {
  bats_run_zsh "mp32vtt '$BATS_TMP_DIR/talk.mp3'"
  [[ "$(cat "$BATS_TMP_DIR/curl_args.txt")" == *"Authorization: Bearer stored-key"* ]]
}

@test "fails with the message of secret-read when the secret is missing" {
  secret-read() {
    echo "Unknown secret $1, set it with: secret-write $1" >&2
    return 1
  }
  bats_mock secret-read

  bats_run_zsh "mp32vtt '$BATS_TMP_DIR/talk.mp3'"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"secret-write OPENAI_API_KEY_STT"* ]]
  [[ ! -f "$BATS_TMP_DIR/curl_args.txt" ]]
}
