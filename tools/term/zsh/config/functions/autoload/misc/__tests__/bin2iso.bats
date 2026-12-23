bats_load_library 'helper'

setup() {
  bats_tmp_dir

  # bchunk <image> <cue> <prefix> writes <prefix>01.iso
  bchunk() {
    cp "$1" "${3}01.iso"
  }
  bats_mock bchunk

  echo "disc" > "$BATS_TMP_DIR/game.bin"
}

@test "bin2iso writes <name>.iso and removes its temporary cue" {
  bats_run_zsh "cd $BATS_TMP_DIR && bin2iso game.bin"
  [[ "$status" -eq 0 ]]
  [[ "$(cat "$BATS_TMP_DIR/game.iso")" == "disc" ]]
  [[ ! -e "$BATS_TMP_DIR/game.cue" ]]
  [[ -z "$(find "$BATS_TMP_DIR" -name ".bin2iso*")" ]]
}

@test "bin2iso keeps an existing cue file" {
  echo "my cue" > "$BATS_TMP_DIR/game.cue"
  bats_run_zsh "cd $BATS_TMP_DIR && bin2iso game.bin"
  [[ "$status" -eq 0 ]]
  [[ "$(cat "$BATS_TMP_DIR/game.cue")" == "my cue" ]]
}

@test "bin2iso refuses another extension" {
  echo "disc" > "$BATS_TMP_DIR/game.zip"
  bats_run_zsh "cd $BATS_TMP_DIR && bin2iso game.zip"
  [[ "$status" -eq 1 ]]
  [[ ! -e "$BATS_TMP_DIR/game.iso" ]]
}

@test "bin2iso keeps the other tracks next to the source" {
  bchunk() {
    cp "$1" "${3}01.iso"
    echo "audio" > "${3}02.cdr"
  }
  bats_mock bchunk
  bats_run_zsh "cd $BATS_TMP_DIR && bin2iso game.bin"
  [[ "$status" -eq 0 ]]
  [[ "$(cat "$BATS_TMP_DIR/game02.cdr")" == "audio" ]]
}

@test "bin2iso keeps an existing track, unless --force" {
  bchunk() {
    cp "$1" "${3}01.iso"
    echo "audio" > "${3}02.cdr"
  }
  bats_mock bchunk
  echo "mine" > "$BATS_TMP_DIR/game02.cdr"

  bats_run_zsh "cd $BATS_TMP_DIR && bin2iso game.bin"
  [[ "$status" -eq 1 ]]
  [[ "$(cat "$BATS_TMP_DIR/game02.cdr")" == "mine" ]]
  [[ ! -e "$BATS_TMP_DIR/game.iso" ]]

  bats_run_zsh "cd $BATS_TMP_DIR && bin2iso --force game.bin"
  [[ "$status" -eq 0 ]]
  [[ "$(cat "$BATS_TMP_DIR/game02.cdr")" == "audio" ]]
}
