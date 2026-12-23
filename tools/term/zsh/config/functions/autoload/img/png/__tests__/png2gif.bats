bats_load_library 'helper'

setup() {
	bats_tmp_dir
	magick -size 10x10 xc:red "$BATS_TMP_DIR/a.png"
}

@test "png2gif a.png writes a.gif" {
	bats_run_zsh "png2gif $BATS_TMP_DIR/a.png"
	[[ "$status" -eq 0 ]]
	[[ -s "$BATS_TMP_DIR/a.gif" ]]
	[[ "$(file --brief --mime-type "$BATS_TMP_DIR/a.gif")" == "image/gif" ]]
}

@test "png2gif fails on an input of the wrong extension" {
	magick -size 10x10 xc:green "$BATS_TMP_DIR/c.jpg"
	bats_run_zsh "png2gif $BATS_TMP_DIR/c.jpg"
	[[ "$status" -eq 1 ]]
	[[ ! -e "$BATS_TMP_DIR/c.gif" ]]
}
