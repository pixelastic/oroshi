bats_load_library 'helper'

setup() {
  bats_tmp_dir
  # Calibre needs a config folder it can write to
  export CALIBRE_CONFIG_DIRECTORY="$BATS_TMP_DIR/calibre"
  FIXTURE="$BATS_TEST_DIRNAME/fixtures/simple.epub"
  cp "$FIXTURE" "$BATS_TMP_DIR/simple.epub"
}

@test "converts to .md" {
  bats_run_zsh "cd $BATS_TMP_DIR && epub2md simple.epub"
  [[ "$status" -eq 0 ]]
  [[ -f "$BATS_TMP_DIR/simple.md" ]]
  [[ ! -f "$BATS_TMP_DIR/simple.txt" ]]
  grep -q "Simple Test Book" "$BATS_TMP_DIR/simple.md"
}

@test "processes multiple files" {
  cp "$FIXTURE" "$BATS_TMP_DIR/other.epub"
  bats_run_zsh "cd $BATS_TMP_DIR && epub2md simple.epub other.epub"
  [[ "$status" -eq 0 ]]
  [[ -f "$BATS_TMP_DIR/simple.md" ]]
  [[ -f "$BATS_TMP_DIR/other.md" ]]
}

@test "epub2md keeps an existing txt file of the same name" {
  echo "notes" > "$BATS_TMP_DIR/simple.txt"
  bats_run_zsh "cd $BATS_TMP_DIR && epub2md simple.epub"
  [[ "$status" -eq 0 ]]
  [[ "$(cat "$BATS_TMP_DIR/simple.txt")" == "notes" ]]
}
