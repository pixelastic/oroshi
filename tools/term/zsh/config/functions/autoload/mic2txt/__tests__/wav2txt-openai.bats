bats_load_library 'helper'

setup() {
  bats_tmp_dir
  sourcePrefix="source '${OROSHI_ROOT}/tools/term/zsh/config/functions/autoload/mic2txt/__lib/wav2txt-openai'"
}

# --- transcribeFile ---

@test "transcribeFile sends the OPENAI_API_KEY_WHISPER secret as bearer key" {
  secret-read() { [[ "$1" == OPENAI_API_KEY_WHISPER ]] && printf 'stored-key'; }
  curl() { printf '%s\n' "$@"; }
  bats_mock secret-read curl

  touch "$BATS_TMP_DIR/recording.wav"
  bats_run_zsh "$sourcePrefix && transcribeFile '$BATS_TMP_DIR/recording.wav'"
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"Authorization: Bearer stored-key"* ]]
}

@test "transcribeFile fails with the message of secret-read when the secret is missing" {
  secret-read() {
    echo "Unknown secret $1, set it with: secret-write $1" >&2
    return 1
  }
  curl() { echo "should not be called"; }
  bats_mock secret-read curl

  touch "$BATS_TMP_DIR/recording.wav"
  bats_run_zsh "$sourcePrefix && transcribeFile '$BATS_TMP_DIR/recording.wav'"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"Unknown secret OPENAI_API_KEY_WHISPER"* ]]
  [[ "$output" != *"should not be called"* ]]
}
