bats_load_library 'helper'

setup() {
  bats_tmp_dir

  LIB="$(dirname "$BATS_TEST_DIRNAME")/claude-cost-file.zsh"
  TARGET="$BATS_TMP_DIR/folder/target.json"
}

@test "writes stdin to the target and creates its folder" {
  bats_run_zsh "source '$LIB' && echo '{\"a\":1}' | __claude-cost-file-write '$TARGET'"
  [[ "$status" -eq 0 ]]
  [[ "$(<"$TARGET")" == '{"a":1}' ]]
}

@test "replaces the target by a rename, so a reader never sees half a file" {
  mkdir -p "$(dirname "$TARGET")"
  echo old >"$TARGET"
  local inodeBefore="$(stat --format=%i "$TARGET")"
  bats_run_zsh "source '$LIB' && echo new | __claude-cost-file-write '$TARGET'"
  [[ "$(<"$TARGET")" == "new" ]]
  [[ "$(stat --format=%i "$TARGET")" != "$inodeBefore" ]]
}

@test "leaves no temporary file behind" {
  bats_run_zsh "source '$LIB' && echo new | __claude-cost-file-write '$TARGET'"
  [[ "$(fd --type file . "$(dirname "$TARGET")" | wc --lines)" -eq 1 ]]
}
