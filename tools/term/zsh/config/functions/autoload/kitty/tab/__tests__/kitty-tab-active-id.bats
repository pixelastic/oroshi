bats_load_library 'helper'

# Mock kitty-remote ls: tab 1 holds window 10, tab 2 holds window 20.
# MOCK_ACTIVE_TAB_ID is the tab flagged is_active ("" for none).
# MOCK_FOCUSED_TAB_ID is the tab flagged is_focused ("" when the OS Window has
# no focus)
setup() {
  kitty-remote() {
    jq --null-input \
      --arg active "$MOCK_ACTIVE_TAB_ID" \
      --arg focused "$MOCK_FOCUSED_TAB_ID" '
      [{tabs: [
        {id: 1, windows: [{id: 10}]},
        {id: 2, windows: [{id: 20}]}
      ] | map(. + {
        is_active: (.id | tostring == $active),
        is_focused: (.id | tostring == $focused)
      })}]
    '
  }
  bats_mock kitty-remote
}

@test "prints the active tab id when the OS Window has the focus" {
  bats_mock_env MOCK_ACTIVE_TAB_ID 2
  bats_mock_env MOCK_FOCUSED_TAB_ID 2

  bats_run_zsh "kitty-tab-active-id"

  [[ "$status" -eq 0 ]]
  [[ "$output" = "2" ]]
}

@test "prints the active tab id when the OS Window has no focus and no tab is focused" {
  bats_mock_env MOCK_ACTIVE_TAB_ID 2
  bats_mock_env MOCK_FOCUSED_TAB_ID ""

  bats_run_zsh "kitty-tab-active-id"

  [[ "$status" -eq 0 ]]
  [[ "$output" = "2" ]]
}

@test "fails with a stderr message when no tab is active" {
  bats_mock_env MOCK_ACTIVE_TAB_ID ""
  bats_mock_env MOCK_FOCUSED_TAB_ID ""

  bats_run_zsh "kitty-tab-active-id 2>&1 >/dev/null"

  [[ "$status" -ne 0 ]]
  [[ "$output" == *"active"* ]]
}

@test "prints nothing on stdout when no tab is active" {
  bats_mock_env MOCK_ACTIVE_TAB_ID ""
  bats_mock_env MOCK_FOCUSED_TAB_ID ""

  bats_run_zsh "kitty-tab-active-id 2>/dev/null"

  [[ "$status" -ne 0 ]]
  [[ "$output" = "" ]]
}
