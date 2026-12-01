bats_load_library 'helper'

setup() {
  bats_tmp_dir
  POST_COMPACT_HOOK="$BATS_TEST_DIRNAME/../postCompact"
  kitty-notify() { printf '%s' "$*" > "$BATS_TMP_DIR/kitty-notify-args"; }
  bats_mock kitty-notify
}

@test "plays the compact sound after a manual compact" {
  bats_run_zsh "$POST_COMPACT_HOOK" <<< '{"trigger":"manual"}'

  [[ "$(cat "$BATS_TMP_DIR/kitty-notify-args")" = "--sound claude-compact.mp3" ]]
}

@test "plays the compact sound after an auto compact" {
  bats_run_zsh "$POST_COMPACT_HOOK" <<< '{"trigger":"auto"}'

  [[ "$(cat "$BATS_TMP_DIR/kitty-notify-args")" = "--sound claude-compact.mp3" ]]
}

@test "exits 0" {
  bats_run_zsh "$POST_COMPACT_HOOK" <<< '{"trigger":"manual"}'

  [[ "$status" -eq 0 ]]
}
