bats_load_library 'helper'

setup() {
  bats_tmp_dir
  # Record any secret read, so a test can assert there is none
  secret-read() {
    echo "$1" > "$BATS_TMP_DIR/secret_read.txt"
    return 1
  }
  wget() { printf '%s\n' "$@" > "$BATS_TMP_DIR/wget_args.txt"; }
  bats_mock secret-read wget
}

@test "calls the free endpoint without a key" {
  bats_run_zsh "url2img https://example.com '$BATS_TMP_DIR/out.png'"
  [[ "$status" -eq 0 ]]
  [[ "$(cat "$BATS_TMP_DIR/wget_args.txt")" == *"https://api.microlink.io/?url="* ]]
  [[ "$(cat "$BATS_TMP_DIR/wget_args.txt")" != *"apiKey"* ]]
}

@test "does not read any secret" {
  bats_run_zsh "url2img https://example.com '$BATS_TMP_DIR/out.png'"
  [[ ! -f "$BATS_TMP_DIR/secret_read.txt" ]]
}
