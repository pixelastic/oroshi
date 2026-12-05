bats_load_library 'helper'

setup() {
  kitty-window-id-by-name() {
    [[ "$1" == "alpha" ]] && { echo "10"; return 0; }
    echoerr "Error: No window named '$1'"
    return 1
  }
  bats_mock kitty-window-id-by-name
}

@test "succeeds when a window has the name" {
  bats_run_zsh "kitty-window-exists alpha"

  [[ "$status" -eq 0 ]]
}

@test "fails without output when no window has the name" {
  bats_run_zsh "kitty-window-exists gamma"

  [[ "$status" -eq 1 ]]
  [[ "$output" = "" ]]
}

@test "fails with a usage message when called without name" {
  bats_run_zsh "kitty-window-exists"

  [[ "$status" -eq 2 ]]
  [[ "$output" == *"Usage"* ]]
}
