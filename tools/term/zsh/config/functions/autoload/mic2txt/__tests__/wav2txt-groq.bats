bats_load_library 'helper'

setup() {
  bats_tmp_dir
  sourcePrefix="source '${OROSHI_ROOT}/tools/term/zsh/config/functions/autoload/mic2txt/__lib/wav2txt-groq'"
}

# --- isFileTooBig ---

@test "isFileTooBig returns true for files >= 25MB" {
  truncate -s 26214400 "$BATS_TMP_DIR/big.wav"
  bats_run_zsh "$sourcePrefix && isFileTooBig '$BATS_TMP_DIR/big.wav'"
  [[ "$status" -eq 0 ]]
}

@test "isFileTooBig returns false for files < 25MB" {
  truncate -s 1000 "$BATS_TMP_DIR/small.wav"
  bats_run_zsh "$sourcePrefix && isFileTooBig '$BATS_TMP_DIR/small.wav'"
  [[ "$status" -ne 0 ]]
}

# --- transcribeFile ---

@test "transcribeFile outputs plain text from a single curl call" {
  secret-get() { printf "stored-key"; }
  curl() { echo "bonjour le monde"; }
  bats_mock secret-get curl

  touch "$BATS_TMP_DIR/recording.wav"
  bats_run_zsh "$sourcePrefix && transcribeFile '$BATS_TMP_DIR/recording.wav'"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "bonjour le monde" ]]
}

@test "transcribeFile sends the GROQ_WAV2TXT_API_KEY secret as bearer key" {
  secret-get() { [[ "$1" == GROQ_WAV2TXT_API_KEY ]] && printf 'stored-key'; }
  curl() { printf '%s\n' "$@"; }
  bats_mock secret-get curl

  touch "$BATS_TMP_DIR/recording.wav"
  bats_run_zsh "$sourcePrefix && transcribeFile '$BATS_TMP_DIR/recording.wav'"
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"Authorization: Bearer stored-key"* ]]
}

@test "transcribeFile fails with the message of secret-get when the secret is missing" {
  secret-get() {
    echo "Unknown secret $1, set it with: secret-set $1" >&2
    return 1
  }
  curl() { echo "should not be called"; }
  bats_mock secret-get curl

  touch "$BATS_TMP_DIR/recording.wav"
  bats_run_zsh "$sourcePrefix && transcribeFile '$BATS_TMP_DIR/recording.wav'"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"Unknown secret GROQ_WAV2TXT_API_KEY"* ]]
  [[ "$output" != *"should not be called"* ]]
}

# --- splitAndTranscribe ---

@test "splitAndTranscribe splits, transcribes each chunk, concatenates" {
  # Mock audio-split to create fake parts and print their paths
  audio-split() {
    touch "$BATS_TMP_DIR/recording-part1.wav"
    touch "$BATS_TMP_DIR/recording-part2.wav"
    echo "$BATS_TMP_DIR/recording-part1.wav"
    echo "$BATS_TMP_DIR/recording-part2.wav"
  }
  secret-get() { printf "stored-key"; }
  # Mock curl to return different text per chunk
  curl() {
    for arg in "$@"; do
      [[ "$arg" == file=@*part1* ]] && { echo "première partie"; return; }
      [[ "$arg" == file=@*part2* ]] && { echo "deuxième partie"; return; }
    done
  }
  bats_mock audio-split secret-get curl

  touch "$BATS_TMP_DIR/recording.wav"
  bats_run_zsh "$sourcePrefix && splitAndTranscribe '$BATS_TMP_DIR/recording.wav'"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "première partie deuxième partie" ]]

  # Verify temp chunk files were cleaned up
  [[ ! -f "$BATS_TMP_DIR/recording-part1.wav" ]]
  [[ ! -f "$BATS_TMP_DIR/recording-part2.wav" ]]
}
