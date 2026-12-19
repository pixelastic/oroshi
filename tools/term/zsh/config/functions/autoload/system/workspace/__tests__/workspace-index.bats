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
}

@test "prints the index of a workspace" {
  bats_run_zsh "workspace-index backstage"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "0" ]]
}

@test "writes the index to REPLY and prints nothing with --reply" {
  bats_run_zsh "workspace-index main --reply; echo \"reply=\$REPLY\""
  [[ "$status" -eq 0 ]]
  [[ "$output" == "reply=1" ]]
}

@test "fails and names the workspace when it is not in the map" {
  bats_run_zsh "workspace-index nope"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"nope"* ]]
}

@test "reads a changed map at once" {
  bats_run_zsh "workspace-index spotify"
  [[ "$output" == "2" ]]

  jq '.workspaces.spotify = 7' "$MOCK_OROSHI_WORKSPACE_MAP" >"$BATS_TMP_DIR/new.json"
  mv "$BATS_TMP_DIR/new.json" "$MOCK_OROSHI_WORKSPACE_MAP"

  bats_run_zsh "workspace-index spotify"
  [[ "$output" == "7" ]]
}

@test "the real map names the main workspace" {
  unset MOCK_OROSHI_WORKSPACE_MAP
  bats_run_zsh "workspace-index main"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "1" ]]
}
