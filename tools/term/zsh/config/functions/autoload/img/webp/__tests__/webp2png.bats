bats_load_library 'helper'

setup() {
	bats_disable_worktree_aware
	bats_tmp_dir
	magick -size 10x10 xc:red "$BATS_TMP_DIR/a.webp"
}

@test "webp2png a.webp writes a.png" {
	bats_run_zsh "webp2png $BATS_TMP_DIR/a.webp"
	[[ "$status" -eq 0 ]]
	[[ -s "$BATS_TMP_DIR/a.png" ]]
}

@test "webp2png fails on an input of the wrong extension" {
	magick -size 10x10 xc:green "$BATS_TMP_DIR/c.gif"
	bats_run_zsh "webp2png $BATS_TMP_DIR/c.gif"
	[[ "$status" -eq 1 ]]
	[[ ! -e "$BATS_TMP_DIR/c.png" ]]
}
