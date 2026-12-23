bats_load_library 'helper'

setup() {
	bats_tmp_dir
	printf "%s" "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"10\" height=\"10\"><rect width=\"10\" height=\"10\" fill=\"red\"/></svg>" > "$BATS_TMP_DIR/a.svg"
}

@test "svg2jpg a.svg writes a.jpg" {
	bats_run_zsh "svg2jpg $BATS_TMP_DIR/a.svg"
	[[ "$status" -eq 0 ]]
	[[ -s "$BATS_TMP_DIR/a.jpg" ]]
	[[ "$(file --brief --mime-type "$BATS_TMP_DIR/a.jpg")" == "image/jpeg" ]]
}

@test "svg2jpg fails on an input of the wrong extension" {
	magick -size 10x10 xc:green "$BATS_TMP_DIR/c.png"
	bats_run_zsh "svg2jpg $BATS_TMP_DIR/c.png"
	[[ "$status" -eq 1 ]]
	[[ ! -e "$BATS_TMP_DIR/c.jpg" ]]
}
