bats_load_library 'helper'

# Mock kitty-remote ls: tab 1 (active) holds window 10, tab 2 holds window 20
setup() {
  kitty-remote() {
    cat <<'MOCK_JSON'
[{"tabs":[
  {"id":1,"is_active":true,"windows":[{"id":10}]},
  {"id":2,"is_active":false,"windows":[{"id":20}]}
]}]
MOCK_JSON
  }
  bats_mock kitty-remote
}

@test "succeeds for the active tab" {
  bats_run_zsh "kitty-tab-is-active 1"

  [[ "$status" -eq 0 ]]
}

@test "fails for an inactive tab" {
  bats_run_zsh "kitty-tab-is-active 2"

  [[ "$status" -eq 1 ]]
}

@test "defaults to the current tab when called without argument: active" {
  bats_run_zsh "KITTY_WINDOW_ID=10 kitty-tab-is-active"

  [[ "$status" -eq 0 ]]
}

@test "defaults to the current tab when called without argument: inactive" {
  bats_run_zsh "KITTY_WINDOW_ID=20 kitty-tab-is-active"

  [[ "$status" -eq 1 ]]
}
