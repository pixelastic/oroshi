bats_load_library 'helper'

@test "prints KITTY_WINDOW_ID" {
  bats_run_zsh "KITTY_WINDOW_ID=42 kitty-window-current-id"

  [[ "$status" -eq 0 ]]
  [[ "$output" = "42" ]]
}

@test "fails with a stderr message when KITTY_WINDOW_ID is empty" {
  bats_run_zsh "KITTY_WINDOW_ID= kitty-window-current-id 2>&1 >/dev/null"

  [[ "$status" -ne 0 ]]
  [[ "$output" == *"KITTY_WINDOW_ID"* ]]
}

@test "does not fall back to the active window when KITTY_WINDOW_ID is empty" {
  bats_run_zsh "KITTY_WINDOW_ID= kitty-window-current-id 2>/dev/null"

  [[ "$status" -ne 0 ]]
  [[ "$output" = "" ]]
}
