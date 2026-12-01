bats_load_library 'helper'

setup() {
  # Mock kitty-remote: tab 1 holds window 10, tab 2 holds window 20
  kitty-remote() {
    cat <<'MOCK_JSON'
[{"tabs":[{"id":1,"title":"main tab","windows":[{"id":10}]},{"id":2,"title":"tangent: grill","windows":[{"id":20}]}]}]
MOCK_JSON
  }
  bats_mock kitty-remote
}

@test "prints the title of the current tab by default" {
  bats_run_zsh "KITTY_WINDOW_ID=20 kitty-tab-title"
  [[ "$status" -eq 0 ]]
  [[ "$output" = "tangent: grill" ]]
}

@test "prints the title of the tab given as override" {
  bats_run_zsh "KITTY_WINDOW_ID=20 kitty-tab-title 1"
  [[ "$status" -eq 0 ]]
  [[ "$output" = "main tab" ]]
}

@test "fails when the given tab does not exist" {
  bats_run_zsh "kitty-tab-title 99"
  [[ "$status" -eq 1 ]]
  [[ "$output" = "" ]]
}
