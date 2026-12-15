bats_load_library 'helper'

setup() {
  bats_tmp_dir
  rawScript="$OROSHI_ROOT/tools/term/zsh/config/functions/autoload/mic2txt/__lib/openai/wav2txt-raw"
  touch "$BATS_TMP_DIR/recording.wav"
}

@test "outputs plain text from a single curl call" {
  secret-read() { printf "stored-key"; }
  curl() { echo "bonjour le monde"; }
  bats_mock secret-read curl

  bats_run_zsh "'$rawScript' '$BATS_TMP_DIR/recording.wav'"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "bonjour le monde" ]]
}

@test "sends the OPENAI_API_KEY_STT secret as bearer key" {
  secret-read() { [[ "$1" == OPENAI_API_KEY_STT ]] && printf 'stored-key'; }
  curl() { printf '%s\n' "$@"; }
  bats_mock secret-read curl

  bats_run_zsh "'$rawScript' '$BATS_TMP_DIR/recording.wav'"
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"Authorization: Bearer stored-key"* ]]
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
  [[ "$output" == *"Unknown secret OPENAI_API_KEY_STT"* ]]
  [[ "$output" != *"should not be called"* ]]
}
