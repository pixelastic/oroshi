bats_load_library 'helper'

setup() {
  bats_tmp_dir
  # Point the helper to a map of our own, with the same shape as the real one
  export MOCK_OROSHI_WORKSPACE_MAP="$BATS_TMP_DIR/workspaces.json"
  cat >"$MOCK_OROSHI_WORKSPACE_MAP" <<'JSON'
{
  "workspaces": { "backstage": 0, "main": 1, "spotify": 2 },
  "classes": { "oroshi-real-web": "backstage", "spotify.Spotify": "spotify" }
}
JSON
  # wmctrl records its arguments instead of switching a real desktop
  wmctrl() { echo "$@" >>"$BATS_TMP_DIR/wmctrl-calls"; }
  bats_mock wmctrl
}

@test "switches to a workspace by name" {
  bats_run_zsh "workspace-switch backstage"
  [[ "$status" -eq 0 ]]
  [[ "$(cat "$BATS_TMP_DIR/wmctrl-calls")" == "-s 0" ]]
}

@test "switches to a workspace by number, counted from 1" {
  bats_run_zsh "workspace-switch 2"
  [[ "$status" -eq 0 ]]
  [[ "$(cat "$BATS_TMP_DIR/wmctrl-calls")" == "-s 1" ]]
}

@test "fails and calls nothing for an unknown name" {
  bats_run_zsh "workspace-switch nope"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"nope"* ]]
  [[ ! -e "$BATS_TMP_DIR/wmctrl-calls" ]]
}
