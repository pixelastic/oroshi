bats_load_library 'helper'

# Mock kitty-remote ls: tab 1 (active) holds window 10, tab 2 holds window 20
setup() {
  kitty-remote() {
    cat <<'MOCK_JSON'
[{"tabs":[
  {"id":1,"is_active":true,"windows":[{"id":10}]},
  {"id":2,"is_active":false,"windows":[{"id":20},{"id":21}]}
]}]
MOCK_JSON
  }
  bats_mock kitty-remote
}

@test "prints the tab that holds the window of KITTY_WINDOW_ID" {
  bats_run_zsh "KITTY_WINDOW_ID=10 kitty-tab-current-id"

  [[ "$status" -eq 0 ]]
  [[ "$output" = "1" ]]
}

@test "prints a tab that is not the active tab" {
  bats_run_zsh "KITTY_WINDOW_ID=21 kitty-tab-current-id"

  [[ "$status" -eq 0 ]]
  [[ "$output" = "2" ]]
}

@test "fails with a stderr message when KITTY_WINDOW_ID is empty" {
  bats_run_zsh "KITTY_WINDOW_ID= kitty-tab-current-id 2>&1 >/dev/null"

  [[ "$status" -ne 0 ]]
  [[ "$output" == *"KITTY_WINDOW_ID"* ]]
}

@test "does not fall back to the active tab when KITTY_WINDOW_ID is empty" {
  bats_run_zsh "KITTY_WINDOW_ID= kitty-tab-current-id 2>/dev/null"

  [[ "$status" -ne 0 ]]
  [[ "$output" = "" ]]
}

@test "fails with a stderr message when no tab holds the window" {
  bats_run_zsh "KITTY_WINDOW_ID=99 kitty-tab-current-id 2>&1 >/dev/null"

  [[ "$status" -ne 0 ]]
  [[ "$output" == *"99"* ]]
}
