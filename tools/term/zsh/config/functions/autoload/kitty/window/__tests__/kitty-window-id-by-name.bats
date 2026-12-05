bats_load_library 'helper'

# Mock kitty-remote ls: window 10 is named "alpha", window 20 is named "beta",
# window 11 has no name
setup() {
  kitty-remote() {
    cat <<'MOCK_JSON'
[{"tabs":[
  {"id":1,"windows":[
    {"id":10,"user_vars":{"oroshi_windowName":"alpha"}},
    {"id":11,"user_vars":{}}
  ]},
  {"id":2,"windows":[{"id":20,"user_vars":{"oroshi_windowName":"beta"}}]}
]}]
MOCK_JSON
  }
  bats_mock kitty-remote
}

@test "prints the id of the window with the given name" {
  bats_run_zsh "kitty-window-id-by-name alpha"

  [[ "$status" -eq 0 ]]
  [[ "$output" = "10" ]]
}

@test "prints the id of a window in another tab" {
  bats_run_zsh "kitty-window-id-by-name beta"

  [[ "$status" -eq 0 ]]
  [[ "$output" = "20" ]]
}

@test "fails with a stderr message when no window has this name" {
  bats_run_zsh "kitty-window-id-by-name gamma 2>&1 >/dev/null"

  [[ "$status" -eq 1 ]]
  [[ "$output" == *"gamma"* ]]
}

@test "prints nothing on stdout when no window has this name" {
  bats_run_zsh "kitty-window-id-by-name gamma 2>/dev/null"

  [[ "$status" -ne 0 ]]
  [[ "$output" = "" ]]
}

@test "fails with a usage message when called without name" {
  bats_run_zsh "kitty-window-id-by-name 2>&1 >/dev/null"

  [[ "$status" -eq 2 ]]
  [[ "$output" == *"Usage"* ]]
}
