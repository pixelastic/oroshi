bats_load_library 'helper'

setup() {
	bats_tmp_dir
	magick -size 10x10 xc:red "$BATS_TMP_DIR/a.tif"
}

@test "tif2jpg a.tif writes a.jpg" {
	bats_run_zsh "tif2jpg $BATS_TMP_DIR/a.tif"
	[[ "$status" -eq 0 ]]
	[[ -s "$BATS_TMP_DIR/a.jpg" ]]
	[[ "$(file --brief --mime-type "$BATS_TMP_DIR/a.jpg")" == "image/jpeg" ]]
}

@test "tif2jpg fails on an input of the wrong extension" {
	magick -size 10x10 xc:green "$BATS_TMP_DIR/c.gif"
	bats_run_zsh "tif2jpg $BATS_TMP_DIR/c.gif"
	[[ "$status" -eq 1 ]]
	[[ ! -e "$BATS_TMP_DIR/c.jpg" ]]
}
