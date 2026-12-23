bats_load_library 'helper'

setup() {
	bats_tmp_dir
	# Red on top, blue at the bottom
	magick -size 8x4 xc:red -size 8x4 xc:blue -append "$BATS_TMP_DIR/a.dds"
}

@test "dds2png a.dds writes a flipped a.png" {
	bats_run_zsh "dds2png $BATS_TMP_DIR/a.dds"
	[[ "$status" -eq 0 ]]
	[[ "$(file --brief --mime-type "$BATS_TMP_DIR/a.png")" == "image/png" ]]
	[[ "$(magick "$BATS_TMP_DIR/a.png" -format '%[pixel:p{0,0}]' info:)" == "srgb(0,0,255)" ]]
}

@test "dds2png skips an existing output" {
	echo "original" >"$BATS_TMP_DIR/a.png"
	bats_run_zsh "dds2png $BATS_TMP_DIR/a.dds"
	[[ "$status" -eq 0 ]]
	[[ "$(cat "$BATS_TMP_DIR/a.png")" == "original" ]]
}
