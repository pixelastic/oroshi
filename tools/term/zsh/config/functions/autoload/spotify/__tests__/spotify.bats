bats_load_library 'helper'

setup() {
  bats_tmp_dir
  # Every collaborator records its call instead of touching a real desktop
  workspace-switch() { echo "$@" >>"$BATS_TMP_DIR/workspace-switch-calls"; }
  spotify-toggle-pause() { echo "toggle" >>"$BATS_TMP_DIR/toggle-calls"; }
  nohup() { echo "$@" >>"$BATS_TMP_DIR/nohup-calls"; }
  bats_mock workspace-switch spotify-toggle-pause nohup
}

@test "starts Spotify without switching workspace" {
  spotify-is-running() { return 1; }
  bats_mock spotify-is-running

  bats_run_zsh "spotify"
  [[ "$status" -eq 0 ]]
  # nohup runs as a background job, so wait until it has recorded its call
  for _ in {1..20}; do
    [[ -f "$BATS_TMP_DIR/nohup-calls" ]] && break
    sleep 0.1
  done
  [[ "$(cat "$BATS_TMP_DIR/nohup-calls")" == "/snap/bin/spotify" ]]
  [[ ! -f "$BATS_TMP_DIR/workspace-switch-calls" ]]
}

@test "toggles play and pause when Spotify already runs" {
  spotify-is-running() { return 0; }
  bats_mock spotify-is-running

  bats_run_zsh "spotify"
  [[ "$status" -eq 0 ]]
  [[ "$(cat "$BATS_TMP_DIR/toggle-calls")" == "toggle" ]]
  [[ ! -f "$BATS_TMP_DIR/nohup-calls" ]]
  [[ ! -f "$BATS_TMP_DIR/workspace-switch-calls" ]]
}
