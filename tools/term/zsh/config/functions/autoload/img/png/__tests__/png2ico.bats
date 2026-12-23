bats_load_library 'helper'

setup() {
	bats_tmp_dir
	magick -size 10x10 xc:red "$BATS_TMP_DIR/a.png"
}

@test "png2ico a.png writes a.ico" {
	bats_run_zsh "png2ico $BATS_TMP_DIR/a.png"
	[[ "$status" -eq 0 ]]
	[[ -s "$BATS_TMP_DIR/a.ico" ]]
	[[ "$(file --brief --mime-type "$BATS_TMP_DIR/a.ico")" == "image/vnd.microsoft.icon" ]]
}

@test "png2ico fails on an input of the wrong extension" {
	magick -size 10x10 xc:green "$BATS_TMP_DIR/c.gif"
	bats_run_zsh "png2ico $BATS_TMP_DIR/c.gif"
	[[ "$status" -eq 1 ]]
	[[ ! -e "$BATS_TMP_DIR/c.ico" ]]
}
