bats_load_library 'helper'

setup() {
  bats_tmp_dir
  # Calibre needs a config folder it can write to
  export CALIBRE_CONFIG_DIRECTORY="$BATS_TMP_DIR/calibre"
  cp "$BATS_TEST_DIRNAME/fixtures/simple.epub" "$BATS_TMP_DIR/simple.epub"
}

@test "epub2mobi writes <name>.mobi next to the source" {
  bats_run_zsh "cd $BATS_TMP_DIR && epub2mobi simple.epub"
  [[ "$status" -eq 0 ]]
  [[ -s "$BATS_TMP_DIR/simple.mobi" ]]
}
