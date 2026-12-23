bats_load_library 'helper'

setup() {
  bats_tmp_dir
  ffmpeg -loglevel error -f lavfi -i anullsrc -t 0.1 "$BATS_TMP_DIR/song.mp3"
}

@test "writes a .json file next to the source by default" {
  bats_run_zsh "mp32json $BATS_TMP_DIR/song.mp3"
  [[ "$status" -eq 0 ]]
  [[ "$output" = "" ]]
  run jq -r '.FileType' "$BATS_TMP_DIR/song.json"
  [[ "$output" = "MP3" ]]
}

@test "--stdout prints the JSON and writes no file" {
  bats_run_zsh "mp32json --stdout $BATS_TMP_DIR/song.mp3"
  [[ "$status" -eq 0 ]]
  [[ ! -e "$BATS_TMP_DIR/song.json" ]]
  run jq -r '.FileType' <<<"$output"
  [[ "$output" = "MP3" ]]
}
