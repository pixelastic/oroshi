bats_load_library 'helper'

setup() {
	bats_tmp_dir
	bats_disable_worktree_aware
	libFile="${OROSHI_ROOT}/tools/term/zsh/config/functions/autoload/img/__lib/compressed.zsh"
	magick -size 40x40 xc:none -fill red -draw "rectangle 10,10 29,29" "$BATS_TMP_DIR/padded.png"
}

@test "a trimmed marked image has no mark" {
	bats_run_zsh "source '$libFile' && addCompressedMark '$BATS_TMP_DIR/padded.png' && png-trim '$BATS_TMP_DIR/padded.png' && hasCompressedMark '$BATS_TMP_DIR/padded.png'"
	[[ "$status" -eq 1 ]]
	[[ "$(magick identify -format '%wx%h' "$BATS_TMP_DIR/padded.png")" == "20x20" ]]
}
