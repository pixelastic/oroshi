bats_load_library 'helper'

setup() {
  bats_tmp_dir
  stateFolder="$BATS_TMP_DIR/state"
  mkdir --parents "$stateFolder/zsh" "$BATS_TMP_DIR/home"
}

@test "deletes the dump in the state folder" {
  local dump="$stateFolder/zsh/zcompdump"

  # HOME and OROSHI_FOLDER_STATE are set inside the command, because zsh reads
  # ~/.zshenv, which overwrites them and builds the fpath. A real shell has
  # loaded compinit (reload calls compdump). compdump is stubbed,
  # because compinit calls it to write the dump, which would hide the deletion
  bats_run_zsh "
    export HOME=$BATS_TMP_DIR/home OROSHI_FOLDER_STATE=$stateFolder
    autoload -Uz compinit
    compdump() { :; }
    echo '# stale' >$dump
    oroshi-reload-completion
  "
  [[ "$status" -eq 0 ]]
  [[ ! -e "$dump" ]]
}
