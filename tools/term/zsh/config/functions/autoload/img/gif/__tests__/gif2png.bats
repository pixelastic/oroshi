bats_load_library 'helper'

setup() {
	bats_tmp_dir
	magick -size 10x10 xc:red "$BATS_TMP_DIR/a.gif"
}

@test "gif2png a.gif writes a.png" {
	bats_run_zsh "gif2png $BATS_TMP_DIR/a.gif"
	[[ "$status" -eq 0 ]]
	[[ -s "$BATS_TMP_DIR/a.png" ]]
	[[ "$(file --brief --mime-type "$BATS_TMP_DIR/a.png")" == "image/png" ]]
}

@test "gif2png fails on an input of the wrong extension" {
	magick -size 10x10 xc:green "$BATS_TMP_DIR/c.jpg"
	bats_run_zsh "gif2png $BATS_TMP_DIR/c.jpg"
	[[ "$status" -eq 1 ]]
	[[ ! -e "$BATS_TMP_DIR/c.png" ]]
}
