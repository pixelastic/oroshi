bats_load_library 'helper'

setup() {
  bats_tmp_dir
  bats_mock_env OROSHI_FOLDER_CACHE "$BATS_TMP_DIR"
}

@test "remove: removes a tab entry" {
  mkdir -p "$BATS_TMP_DIR/kitty"
  printf "10\n42\n" >"$BATS_TMP_DIR/kitty/notification"
  kitty-redraw() { :; }
  bats_mock kitty-redraw

  bats_run_zsh "kitty-tab-notification-remove 42"

  [[ "$status" -eq 0 ]]
  run ! grep -q "^42$" "$BATS_TMP_DIR/kitty/notification"
}

@test "remove: does not affect other tab IDs" {
  mkdir -p "$BATS_TMP_DIR/kitty"
  printf "10\n42\n99\n" >"$BATS_TMP_DIR/kitty/notification"
  kitty-redraw() { :; }
  bats_mock kitty-redraw

  bats_run_zsh "kitty-tab-notification-remove 42"

  [[ "$status" -eq 0 ]]
  grep -q "^10$" "$BATS_TMP_DIR/kitty/notification"
  grep -q "^99$" "$BATS_TMP_DIR/kitty/notification"
}

@test "remove: no-op when tab ID not in file" {
  mkdir -p "$BATS_TMP_DIR/kitty"
  echo "10" >"$BATS_TMP_DIR/kitty/notification"
  kitty-redraw() { :; }
  bats_mock kitty-redraw

  bats_run_zsh "kitty-tab-notification-remove 42"

  [[ "$status" -eq 0 ]]
  [[ "$(cat "$BATS_TMP_DIR/kitty/notification")" == "10" ]]
}

@test "remove: no-op when notification file does not exist" {
  kitty-redraw() { :; }
  bats_mock kitty-redraw

  bats_run_zsh "kitty-tab-notification-remove 42"

  [[ "$status" -eq 0 ]]
}

@test "remove: targets the current tab, not the active tab, without argument" {
  mkdir -p "$BATS_TMP_DIR/kitty"
  printf "7\n42\n" >"$BATS_TMP_DIR/kitty/notification"
  kitty-tab-current-id() { echo "42"; }
  kitty-tab-active-id() { echo "7"; }
  kitty-redraw() { :; }
  bats_mock kitty-tab-current-id kitty-tab-active-id kitty-redraw

  bats_run_zsh "kitty-tab-notification-remove"

  [[ "$status" -eq 0 ]]
  run ! grep -q "^42$" "$BATS_TMP_DIR/kitty/notification"
  grep -q "^7$" "$BATS_TMP_DIR/kitty/notification"
}
