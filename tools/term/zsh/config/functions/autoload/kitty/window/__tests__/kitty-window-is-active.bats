bats_load_library 'helper'

# Mock kitty-remote ls: window 10 is the Active Window of the active tab,
# window 11 is inactive, window 20 is active in its inactive tab
setup() {
  kitty-remote() {
    cat <<'MOCK_JSON'
[{"tabs":[
  {"id":1,"is_active":true,"windows":[
    {"id":10,"is_active":true},
    {"id":11,"is_active":false}
  ]},
  {"id":2,"is_active":false,"windows":[{"id":20,"is_active":true}]}
]}]
MOCK_JSON
  }
  bats_mock kitty-remote
}

@test "succeeds for the active window" {
  bats_run_zsh "kitty-window-is-active 10"

  [[ "$status" -eq 0 ]]
}

@test "fails for an inactive window of the active tab" {
  bats_run_zsh "kitty-window-is-active 11"

  [[ "$status" -eq 1 ]]
}

@test "fails for the active window of an inactive tab" {
  bats_run_zsh "kitty-window-is-active 20"

  [[ "$status" -eq 1 ]]
}

@test "defaults to the current window when called without argument: active" {
  bats_run_zsh "KITTY_WINDOW_ID=10 kitty-window-is-active"

  [[ "$status" -eq 0 ]]
}

@test "defaults to the current window when called without argument: inactive" {
  bats_run_zsh "KITTY_WINDOW_ID=11 kitty-window-is-active"

  [[ "$status" -eq 1 ]]
}
