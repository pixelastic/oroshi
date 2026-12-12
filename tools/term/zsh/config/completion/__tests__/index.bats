bats_load_library 'helper'

setup() {
  bats_tmp_dir
  stateFolder="$BATS_TMP_DIR/state"
  mkdir --parents "$BATS_TMP_DIR/home"

  # The loader runs in a copy of its folder, without the dangling symlinks of
  # compdef/ (they point to sources missing on some machines, and make compinit
  # abort)
  cp --recursive --no-dereference \
    "$OROSHI_ROOT/tools/term/zsh/config/completion" "$BATS_TMP_DIR/completion"
  find "$BATS_TMP_DIR/completion" -xtype l -delete

  # HOME and OROSHI_FOLDER_STATE are set inside the command, because zsh reads
  # ~/.zshenv, which overwrites them. The state subfolder is deliberately not
  # created.
  runLoader="
    export HOME=$BATS_TMP_DIR/home OROSHI_FOLDER_STATE=$stateFolder
    source $BATS_TMP_DIR/completion/index.zsh
  "
}

@test "loader: writes the dump in the state folder" {
  bats_run_zsh "$runLoader"
  [[ "$status" -eq 0 ]]
  [[ -f "$stateFolder/zsh/zcompdump" ]]
}

@test "loader: does not write a dump in HOME" {
  bats_run_zsh "$runLoader"
  [[ ! -e "$BATS_TMP_DIR/home/.zcompdump" ]]
}

@test "loader: creates the state subfolder when missing" {
  [[ ! -d "$stateFolder/zsh" ]]
  bats_run_zsh "$runLoader"
  [[ -d "$stateFolder/zsh" ]]
}

@test "loader: reuses a fresh dump without regenerating it" {
  mkdir --parents "$stateFolder/zsh"
  echo "# marker" >"$stateFolder/zsh/zcompdump"

  bats_run_zsh "$runLoader"
  [[ "$(cat "$stateFolder/zsh/zcompdump")" = "# marker" ]]
}
