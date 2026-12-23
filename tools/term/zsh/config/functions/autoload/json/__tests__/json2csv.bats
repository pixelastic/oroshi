bats_load_library 'helper'

setup() {
  bats_tmp_dir
  echo '[{"name":"one","count":1}]' >"$BATS_TMP_DIR/data.json"
}

@test "writes a .csv file next to the source by default" {
  bats_run_zsh "json2csv $BATS_TMP_DIR/data.json"
  [[ "$status" -eq 0 ]]
  [[ "$output" = "" ]]
  run cat "$BATS_TMP_DIR/data.csv"
  [[ "${lines[0]}" = '"name","count"' ]]
  [[ "${lines[1]}" = '"one",1' ]]
}

@test "--stdout prints the CSV and writes no file" {
  bats_run_zsh "json2csv --stdout $BATS_TMP_DIR/data.json"
  [[ "$status" -eq 0 ]]
  [[ "${lines[0]}" = '"name","count"' ]]
  [[ ! -e "$BATS_TMP_DIR/data.csv" ]]
}
