bats_load_library 'helper'

setup() {
	bats_tmp_dir
	bats_disable_worktree_aware
	libFile="${OROSHI_ROOT}/tools/term/zsh/config/functions/autoload/img/__lib/compressed.zsh"
	magick -size 32x32 plasma:fractal "$BATS_TMP_DIR/raw.png"
}

@test "the output of a marked image has no mark" {
	bats_run_zsh "source '$libFile' && addCompressedMark '$BATS_TMP_DIR/raw.png' && cd '$BATS_TMP_DIR' && img-luminosity raw.png 150 && hasCompressedMark raw.luminosity-150.png"
	[[ "$status" -eq 1 ]]
	[[ -f "$BATS_TMP_DIR/raw.luminosity-150.png" ]]
}
