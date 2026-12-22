bats_load_library 'helper'

setup() {
  bats_tmp_dir

  # A main checkout and a worktree, each with its own copy of the extension
  local extensionPath="tools/ubuntu/24.04/extensions/oroshi-topbar"
  MAIN_DIR="$BATS_TMP_DIR/main/$extensionPath"
  WORKTREE_DIR="$BATS_TMP_DIR/worktree/$extensionPath"
  mkdir -p "$MAIN_DIR/lib" "$WORKTREE_DIR/lib"
  cp "$BATS_TEST_DIRNAME/../install" "$BATS_TEST_DIRNAME/../reload" "$WORKTREE_DIR"

  # Where GNOME Shell looks for the extension
  INSTALLED_PATH="$BATS_TMP_DIR/home/.local/share/gnome-shell/extensions/oroshi-topbar@oroshi"

  gnome-extensions() { :; }
  bats_mock gnome-extensions

  RELOAD="HOME=$BATS_TMP_DIR/home OROSHI_ROOT_MAIN=$BATS_TMP_DIR/main source $WORKTREE_DIR/reload"
}

@test "installs a link to the main checkout when nothing is installed" {
  bats_run_zsh "$RELOAD"
  [[ "$status" -eq 0 ]]

  [[ -L "$INSTALLED_PATH" ]]
  [[ "$(readlink "$INSTALLED_PATH")" == "$MAIN_DIR/lib" ]]
}

@test "loads the code of the checkout it runs from" {
  bats_run_zsh "$RELOAD"

  local token="$(cat "$INSTALLED_PATH/dist/token")"
  [[ "$(readlink "$INSTALLED_PATH/dist/$token")" == "$WORKTREE_DIR/lib" ]]
}

@test "replaces a real directory with the link" {
  mkdir -p "$INSTALLED_PATH/dist"

  bats_run_zsh "$RELOAD"
  [[ "$status" -eq 0 ]]

  [[ -L "$INSTALLED_PATH" ]]
  [[ "$(readlink "$INSTALLED_PATH")" == "$MAIN_DIR/lib" ]]
}

@test "repoints a link that targets a worktree" {
  mkdir -p "$(dirname "$INSTALLED_PATH")"
  ln -s "$WORKTREE_DIR/lib" "$INSTALLED_PATH"

  bats_run_zsh "$RELOAD"

  [[ "$(readlink "$INSTALLED_PATH")" == "$MAIN_DIR/lib" ]]
  [[ ! -e "$MAIN_DIR/lib/lib" ]]
}
