bats_load_library 'helper'

setup() {
  bats_tmp_dir
  bats_disable_worktree_aware

  export CALLS="$BATS_TMP_DIR/calls"

  # Fake Kitty: window 77 is the tangent, and every call is logged in order
  kitty-window-list-raw() { printf '77▮2▮slug▮tangent:session/slug▮\n'; }
  kitty-window-focus() { echo "focus $1" >>"$CALLS"; }
  kitty-window-tab-id() { echo "2"; }
  kitty-remote() { echo "remote $*" >>"$CALLS"; }
  bats_mock kitty-window-list-raw kitty-window-focus kitty-window-tab-id kitty-remote
}

@test "closes its own tab without focusing any window" {
  bats_run_zsh "tangent-close-tab"
  [[ "$status" -eq 0 ]]
  [[ "$(cat "$CALLS")" == "remote close-tab --match id:2" ]]
}

@test "keeps its tab open when the tab is not a tangent tab" {
  kitty-window-list-raw() { printf '77▮2▮main▮\n'; }
  bats_mock kitty-window-list-raw
  bats_run_zsh "tangent-close-tab"
  [[ "$status" -eq 0 ]]
  [[ ! -s "$CALLS" ]]
}
