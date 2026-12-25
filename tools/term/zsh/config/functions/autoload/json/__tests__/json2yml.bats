bats_load_library 'helper'

setup() {
  bats_tmp_dir
  echo '{"name":"test","tags":["a"],"version":"1.0"}' >"$BATS_TMP_DIR/file.json"
}

@test "writes a .yml file next to the source by default" {
  bats_run_zsh "json2yml $BATS_TMP_DIR/file.json"
  [[ "$status" -eq 0 ]]
  [[ "$output" = "" ]]
  run cat "$BATS_TMP_DIR/file.yml"
  [[ "${lines[0]}" = 'name: test' ]]
  [[ "${lines[1]}" = 'tags:' ]]
  [[ "${lines[2]}" = '  - a' ]]
  [[ "${lines[3]}" = 'version: "1.0"' ]]
}

@test "--stdout prints the YAML and writes no file" {
  bats_run_zsh "json2yml --stdout $BATS_TMP_DIR/file.json"
  [[ "$status" -eq 0 ]]
  [[ "${lines[0]}" = 'name: test' ]]
  [[ ! -e "$BATS_TMP_DIR/file.yml" ]]
}
