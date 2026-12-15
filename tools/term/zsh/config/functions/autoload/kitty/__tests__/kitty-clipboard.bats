bats_load_library 'helper'

setup() {
  bats_tmp_dir

  # The clipboard is a file in the sandbox dir
  clipboard-write() { echo -n "$1" > "$BATS_TMP_DIR/clipboard.txt"; }
  bats_mock clipboard-write
}

@test "copies the path of a plain clipboard URL" {
  bats_run_zsh "kitty-clipboard 'clipboard:///home/tim/file.txt'"

  [[ "$status" -eq 0 ]]
  [[ "$(cat "$BATS_TMP_DIR/clipboard.txt")" == "/home/tim/file.txt" ]]
}

@test "decodes encoded characters in the path" {
  bats_run_zsh "kitty-clipboard 'clipboard:///home/tim/my%20file%23%281%29.txt'"

  [[ "$status" -eq 0 ]]
  [[ "$(cat "$BATS_TMP_DIR/clipboard.txt")" == "/home/tim/my file#(1).txt" ]]
}

@test "exits non-zero when the URL is missing" {
  bats_run_zsh "kitty-clipboard"

  [[ "$status" -eq 1 ]]
  [[ ! -f "$BATS_TMP_DIR/clipboard.txt" ]]
}
