bats_load_library 'helper'

setup() {
  bats_tmp_dir
  magick -size 4x2 xc:red "$BATS_TMP_DIR/photo.png"
}

@test "writes a .json file next to the source by default" {
  bats_run_zsh "img2json $BATS_TMP_DIR/photo.png"
  [[ "$status" -eq 0 ]]
  [[ "$output" = "" ]]
  run jq '.ImageWidth' "$BATS_TMP_DIR/photo.json"
  [[ "$output" = "4" ]]
}

@test "--stdout prints the JSON and writes no file" {
  bats_run_zsh "img2json --stdout $BATS_TMP_DIR/photo.png"
  [[ "$status" -eq 0 ]]
  [[ ! -e "$BATS_TMP_DIR/photo.json" ]]
  run jq '.ImageHeight' <<<"$output"
  [[ "$output" = "2" ]]
}

@test "rejects a file that is not an image" {
  echo 'hello' >"$BATS_TMP_DIR/notes.txt"
  bats_run_zsh "img2json $BATS_TMP_DIR/notes.txt"
  [[ "$status" -eq 1 ]]
  [[ ! -e "$BATS_TMP_DIR/notes.json" ]]
}

@test "accepts every image format the completion offers" {
  local extension
  echo '<svg xmlns="http://www.w3.org/2000/svg" width="4" height="2"/>' >"$BATS_TMP_DIR/svg.svg"
  bats_run_zsh "img2json $BATS_TMP_DIR/svg.svg"
  [[ "$status" -eq 0 ]]

  for extension in bmp webp avif tiff gif jpg; do
    magick -size 4x2 xc:red "$BATS_TMP_DIR/$extension.$extension"
    bats_run_zsh "img2json $BATS_TMP_DIR/$extension.$extension"
    [[ "$status" -eq 0 ]]
    [[ -f "$BATS_TMP_DIR/$extension.json" ]]
  done
}
