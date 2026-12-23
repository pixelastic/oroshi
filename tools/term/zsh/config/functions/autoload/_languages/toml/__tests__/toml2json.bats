bats_load_library 'helper'

setup() {
  bats_tmp_dir
  echo 'name = "test"' >"$BATS_TMP_DIR/config.toml"
}

@test "writes a .json file next to the source by default" {
  bats_run_zsh "toml2json $BATS_TMP_DIR/config.toml"
  [[ "$status" -eq 0 ]]
  [[ "$output" = "" ]]
  run jq -r '.name' "$BATS_TMP_DIR/config.json"
  [[ "$output" = "test" ]]
}

@test "--stdout prints the JSON and writes no file" {
  bats_run_zsh "toml2json --stdout $BATS_TMP_DIR/config.toml"
  [[ "$status" -eq 0 ]]
  [[ ! -e "$BATS_TMP_DIR/config.json" ]]
  run jq -r '.name' <<<"$output"
  [[ "$output" = "test" ]]
}
