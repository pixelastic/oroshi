bats_load_library 'helper'

setup() {
  bats_tmp_dir

  kitty-remote() {
    echo "$@" >"$BATS_TMP_DIR/args.txt"
    printf 'line 1\nline 2\n'
  }
  bats_mock kitty-remote
}

@test "prints the text of a window" {
  bats_run_zsh "kitty-window-text 11"
  [[ "$status" -eq 0 ]]
  [[ "$output" == $'line 1\nline 2' ]]
}

@test "asks kitty for the given window" {
  bats_run_zsh "kitty-window-text 11"
  [[ "$(cat "$BATS_TMP_DIR/args.txt")" == "get-text --match id:11" ]]
}

@test "exits 2 with usage when no id given" {
  bats_run_zsh "kitty-window-text"
  [[ "$status" -eq 2 ]]
  [[ "$output" == *"Usage"* ]]
}
