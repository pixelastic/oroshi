bats_load_library 'helper'

setup() {
	bats_tmp_dir
	magick -size 10x10 xc:red "$BATS_TMP_DIR/a.png"
}

@test "img-convert converts one file into the format of the output" {
	bats_run_zsh "img-convert $BATS_TMP_DIR/a.png $BATS_TMP_DIR/b.jpg"
	[[ "$status" -eq 0 ]]
	[[ "$(file --brief --mime-type "$BATS_TMP_DIR/b.jpg")" == "image/jpeg" ]]
}

@test "img-convert keeps the background of an svg transparent" {
	printf "%s" "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"10\" height=\"10\"><rect width=\"5\" height=\"10\" fill=\"red\"/></svg>" >"$BATS_TMP_DIR/a.svg"
	bats_run_zsh "img-convert $BATS_TMP_DIR/a.svg $BATS_TMP_DIR/b.png"
	[[ "$status" -eq 0 ]]
	[[ "$(magick "$BATS_TMP_DIR/b.png" -format '%[fx:p{9,0}.a]' info:)" == "0" ]]
}

@test "img-convert removes the compressed mark from the new image" {
	local libFile="${OROSHI_ROOT}/tools/term/zsh/config/functions/autoload/img/__lib/compressed.zsh"
	bats_run_zsh "source '$libFile' && addCompressedMark $BATS_TMP_DIR/a.png && img-convert $BATS_TMP_DIR/a.png $BATS_TMP_DIR/b.jpg && hasCompressedMark $BATS_TMP_DIR/b.jpg"
	[[ "$status" -eq 1 ]]
	[[ -s "$BATS_TMP_DIR/b.jpg" ]]
}

@test "img-convert fails on a file that is not an image" {
	echo "not an image" >"$BATS_TMP_DIR/bad.png"
	bats_run_zsh "img-convert $BATS_TMP_DIR/bad.png $BATS_TMP_DIR/bad.jpg"
	[[ "$status" -ne 0 ]]
	[[ ! -e "$BATS_TMP_DIR/bad.jpg" ]]
}
