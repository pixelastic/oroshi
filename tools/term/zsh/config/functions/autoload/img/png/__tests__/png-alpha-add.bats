bats_load_library 'helper'

setup() {
	bats_tmp_dir
	bats_disable_worktree_aware
	libFile="${OROSHI_ROOT}/tools/term/zsh/config/functions/autoload/img/__lib/compressed.zsh"
	magick -size 32x32 xc:red "$BATS_TMP_DIR/input.png"
}

@test "the output of a marked image has no mark" {
	bats_run_zsh "source '$libFile' && addCompressedMark '$BATS_TMP_DIR/input.png' && png-alpha-add '$BATS_TMP_DIR/input.png' red && hasCompressedMark '$BATS_TMP_DIR/input.transparent.png'"
	[[ "$status" -eq 1 ]]
	[[ -f "$BATS_TMP_DIR/input.transparent.png" ]]
}
