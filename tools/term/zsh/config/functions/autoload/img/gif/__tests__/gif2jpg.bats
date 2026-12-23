bats_load_library 'helper'

setup() {
	bats_tmp_dir
	magick -size 10x10 xc:red "$BATS_TMP_DIR/a.gif"
}

@test "gif2jpg a.gif writes a.jpg" {
	bats_run_zsh "gif2jpg $BATS_TMP_DIR/a.gif"
	[[ "$status" -eq 0 ]]
	[[ -s "$BATS_TMP_DIR/a.jpg" ]]
	[[ "$(file --brief --mime-type "$BATS_TMP_DIR/a.jpg")" == "image/jpeg" ]]
}

@test "gif2jpg fails on an input of the wrong extension" {
	magick -size 10x10 xc:green "$BATS_TMP_DIR/c.png"
	bats_run_zsh "gif2jpg $BATS_TMP_DIR/c.png"
	[[ "$status" -eq 1 ]]
	[[ ! -e "$BATS_TMP_DIR/c.jpg" ]]
}
