bats_load_library 'helper'

setup() {
  bats_tmp_dir

  pandoc() {
    local output="${*: -1}"
    echo "<html>converted</html>" > "$output"
  }
  bats_mock pandoc
}

@test "md2html writes <name>.html next to each source" {
  echo "# A" > "$BATS_TMP_DIR/a.md"
  echo "# B" > "$BATS_TMP_DIR/b.md"
  bats_run_zsh "cd $BATS_TMP_DIR && md2html a.md b.md"
  [[ "$status" -eq 0 ]]
  [[ -f "$BATS_TMP_DIR/a.html" ]]
  [[ -f "$BATS_TMP_DIR/b.html" ]]
}

@test "md2html skips an existing HTML file" {
  echo "# A" > "$BATS_TMP_DIR/a.md"
  echo "existing" > "$BATS_TMP_DIR/a.html"
  bats_run_zsh "cd $BATS_TMP_DIR && md2html a.md"
  [[ "$status" -eq 0 ]]
  [[ "$(cat "$BATS_TMP_DIR/a.html")" == "existing" ]]
}
