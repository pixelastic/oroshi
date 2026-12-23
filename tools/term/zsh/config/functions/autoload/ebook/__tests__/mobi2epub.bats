bats_load_library 'helper'

setup() {
  bats_tmp_dir
  # Calibre needs a config folder it can write to
  export CALIBRE_CONFIG_DIRECTORY="$BATS_TMP_DIR/calibre"
  ebook-convert \
    "$BATS_TEST_DIRNAME/fixtures/simple.epub" \
    "$BATS_TMP_DIR/simple.mobi"
}

@test "mobi2epub writes <name>.epub next to the source" {
  bats_run_zsh "cd $BATS_TMP_DIR && mobi2epub simple.mobi"
  [[ "$status" -eq 0 ]]
  [[ -s "$BATS_TMP_DIR/simple.epub" ]]
}
