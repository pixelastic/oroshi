bats_load_library 'helper'

# Mock kitty-remote ls: tab 1 is "main tab", tab 2 is "worker: fix"
setup() {
  kitty-remote() {
    cat <<'MOCK_JSON'
[{"tabs":[
  {"id":1,"title":"main tab","windows":[{"id":10}]},
  {"id":2,"title":"worker: fix","windows":[{"id":20}]}
]}]
MOCK_JSON
  }
  bats_mock kitty-remote
}

@test "prints the id of the tab with the given title" {
  bats_run_zsh "kitty-tab-id-by-name 'worker: fix'"

  [[ "$status" -eq 0 ]]
  [[ "$output" = "2" ]]
}

@test "fails with a stderr message when no tab has this title" {
  bats_run_zsh "kitty-tab-id-by-name 'unknown' 2>&1 >/dev/null"

  [[ "$status" -ne 0 ]]
  [[ "$output" == *"unknown"* ]]
}

@test "prints nothing on stdout when no tab has this title" {
  bats_run_zsh "kitty-tab-id-by-name 'unknown' 2>/dev/null"

  [[ "$status" -ne 0 ]]
  [[ "$output" = "" ]]
}
