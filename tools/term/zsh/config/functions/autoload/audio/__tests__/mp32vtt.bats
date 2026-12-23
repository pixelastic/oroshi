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

@test "keeps an existing vtt without --force" {
  echo "old" > "$BATS_TMP_DIR/talk.vtt"
  bats_run_zsh "mp32vtt '$BATS_TMP_DIR/talk.mp3'"
  [[ "$status" -eq 0 ]]
  [[ "$(cat "$BATS_TMP_DIR/talk.vtt")" == "old" ]]
}

@test "overwrites an existing vtt with --force" {
  echo "old" > "$BATS_TMP_DIR/talk.vtt"
  bats_run_zsh "mp32vtt --force '$BATS_TMP_DIR/talk.mp3'"
  [[ "$status" -eq 0 ]]
  [[ "$(cat "$BATS_TMP_DIR/talk.vtt")" == "WEBVTT" ]]
}

@test "writes the transcript at the --output path" {
  bats_run_zsh "mp32vtt --output '$BATS_TMP_DIR/other.vtt' '$BATS_TMP_DIR/talk.mp3'"
  [[ "$status" -eq 0 ]]
  [[ "$(cat "$BATS_TMP_DIR/other.vtt")" == "WEBVTT" ]]
}

@test "prints the transcript with --stdout" {
  bats_run_zsh "mp32vtt --stdout '$BATS_TMP_DIR/talk.mp3'"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "WEBVTT" ]]
  [[ ! -e "$BATS_TMP_DIR/talk.vtt" ]]
}

@test "stops the batch on an API error, and shows it" {
  touch "$BATS_TMP_DIR/next.mp3"
  # curl --fail-with-body prints the answer, then fails
  curl() {
    echo "call" >> "$BATS_TMP_DIR/curl_calls.txt"
    [[ " $* " == *" --fail-with-body "* ]] || return 0
    echo '{"error":"Invalid key"}'
    return 22
  }
  bats_mock curl

  bats_run_zsh "mp32vtt '$BATS_TMP_DIR/talk.mp3' '$BATS_TMP_DIR/next.mp3'"
  [[ "$status" -eq 1 ]]
  [[ "$output" == *"Invalid key"* ]]
  [[ ! -e "$BATS_TMP_DIR/talk.vtt" ]]
  [[ "$(wc --lines < "$BATS_TMP_DIR/curl_calls.txt")" == "1" ]]
}
