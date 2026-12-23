bats_load_library 'helper'

setup() {
	bats_tmp_dir
	magick -size 10x10 xc:red "$BATS_TMP_DIR/a.png"
}

@test "png2jpg a.png writes a.jpg" {
	bats_run_zsh "png2jpg $BATS_TMP_DIR/a.png"
	[[ "$status" -eq 0 ]]
	[[ -s "$BATS_TMP_DIR/a.jpg" ]]
	[[ "$(file --brief --mime-type "$BATS_TMP_DIR/a.jpg")" == "image/jpeg" ]]
}

@test "png2jpg converts every input" {
	magick -size 10x10 xc:blue "$BATS_TMP_DIR/b.png"
	bats_run_zsh "png2jpg $BATS_TMP_DIR/a.png $BATS_TMP_DIR/b.png"
	[[ "$status" -eq 0 ]]
	[[ -s "$BATS_TMP_DIR/a.jpg" ]]
	[[ -s "$BATS_TMP_DIR/b.jpg" ]]
}

@test "png2jpg fails on an input of the wrong extension" {
	magick -size 10x10 xc:green "$BATS_TMP_DIR/c.gif"
	bats_run_zsh "png2jpg $BATS_TMP_DIR/c.gif"
	[[ "$status" -eq 1 ]]
	[[ ! -e "$BATS_TMP_DIR/c.jpg" ]]
}
