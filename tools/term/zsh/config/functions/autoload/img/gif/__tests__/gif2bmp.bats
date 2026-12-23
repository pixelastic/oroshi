bats_load_library 'helper'

setup() {
	bats_tmp_dir
	magick -size 10x10 xc:red "$BATS_TMP_DIR/a.gif"
}

@test "gif2bmp a.gif writes a.bmp" {
	bats_run_zsh "gif2bmp $BATS_TMP_DIR/a.gif"
	[[ "$status" -eq 0 ]]
	[[ -s "$BATS_TMP_DIR/a.bmp" ]]
	[[ "$(file --brief --mime-type "$BATS_TMP_DIR/a.bmp")" == "image/bmp" ]]
}

@test "gif2bmp fails on an input of the wrong extension" {
	magick -size 10x10 xc:green "$BATS_TMP_DIR/c.png"
	bats_run_zsh "gif2bmp $BATS_TMP_DIR/c.png"
	[[ "$status" -eq 1 ]]
	[[ ! -e "$BATS_TMP_DIR/c.bmp" ]]
}
