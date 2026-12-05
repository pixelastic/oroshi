bats_load_library 'helper'

# Mock kitty-remote ls: tab 1 (active) holds windows 10 (active) and 11,
# tab 2 (inactive) holds window 20 (active in its own tab).
# MOCK_FOCUSED_TAB_ID is the tab flagged is_focused ("" when the OS Window has
# no focus)
setup() {
  kitty-remote() {
    jq --null-input \
      --arg focused "$MOCK_FOCUSED_TAB_ID" '
      [{tabs: [
        {id: 1, is_active: true, windows: [
          {id: 10, is_active: true},
          {id: 11, is_active: false}
        ]},
        {id: 2, is_active: false, windows: [{id: 20, is_active: true}]}
      ] | map(. + {is_focused: (.id | tostring == $focused)})}]
    '
  }
  bats_mock kitty-remote
}

@test "prints the active window of the active tab" {
  bats_mock_env MOCK_FOCUSED_TAB_ID 1

  bats_run_zsh "kitty-window-active-id"

  [[ "$status" -eq 0 ]]
  [[ "$output" = "10" ]]
}

@test "prints the active window of the active tab when the OS Window has no focus" {
  bats_mock_env MOCK_FOCUSED_TAB_ID ""

  bats_run_zsh "kitty-window-active-id"

  [[ "$status" -eq 0 ]]
  [[ "$output" = "10" ]]
}

@test "fails with a stderr message when no window is active" {
  kitty-remote() {
    echo '[{"tabs":[{"id":1,"is_active":false,"windows":[{"id":10,"is_active":false}]}]}]'
  }
  bats_mock kitty-remote

  bats_run_zsh "kitty-window-active-id 2>&1 >/dev/null"

  [[ "$status" -ne 0 ]]
  [[ "$output" == *"active"* ]]
}

@test "prints nothing on stdout when no window is active" {
  kitty-remote() {
    echo '[{"tabs":[{"id":1,"is_active":false,"windows":[{"id":10,"is_active":false}]}]}]'
  }
  bats_mock kitty-remote

  bats_run_zsh "kitty-window-active-id 2>/dev/null"

  [[ "$status" -ne 0 ]]
  [[ "$output" = "" ]]
}
