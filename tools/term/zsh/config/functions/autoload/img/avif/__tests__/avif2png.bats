bats_load_library 'helper'

setup() {
	bats_tmp_dir
	magick -size 10x10 xc:red "$BATS_TMP_DIR/a.avif"
}

@test "avif2png a.avif writes a.png" {
	bats_run_zsh "avif2png $BATS_TMP_DIR/a.avif"
	[[ "$status" -eq 0 ]]
	[[ -s "$BATS_TMP_DIR/a.png" ]]
	[[ "$(file --brief --mime-type "$BATS_TMP_DIR/a.png")" == "image/png" ]]
}

@test "avif2png fails on an input of the wrong extension" {
	magick -size 10x10 xc:green "$BATS_TMP_DIR/c.gif"
	bats_run_zsh "avif2png $BATS_TMP_DIR/c.gif"
	[[ "$status" -eq 1 ]]
	[[ ! -e "$BATS_TMP_DIR/c.png" ]]
}
