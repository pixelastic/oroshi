bats_load_library 'helper'

setup() {
  bats_tmp_dir
  # Stub the secret store: only MICROLINK_API_KEY is stored
  secret-read() { [[ "$1" == MICROLINK_API_KEY ]] && printf 'stored-key'; }
  wget() { printf '%s\n' "$@" > "$BATS_TMP_DIR/wget_args.txt"; }
  bats_mock secret-read wget
}

@test "sends the MICROLINK_API_KEY secret as apiKey parameter" {
  bats_run_zsh "url2img https://example.com '$BATS_TMP_DIR/out.png'"
  [[ "$status" -eq 0 ]]
  [[ "$(cat "$BATS_TMP_DIR/wget_args.txt")" == *"apiKey=stored-key"* ]]
}

@test "fails with the message of secret-read when the secret is missing" {
  secret-read() {
    echo "Unknown secret $1, set it with: secret-write $1" >&2
    return 1
  }
  bats_mock secret-read

  bats_run_zsh "url2img https://example.com '$BATS_TMP_DIR/out.png'"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"secret-write MICROLINK_API_KEY"* ]]
  [[ ! -f "$BATS_TMP_DIR/wget_args.txt" ]]
}
