bats_load_library 'helper'

setup() {
	bats_disable_worktree_aware
	bats_tmp_dir
	printf "%s" "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"10\" height=\"10\"><rect width=\"10\" height=\"10\" fill=\"red\"/></svg>" > "$BATS_TMP_DIR/a.svg"
}

@test "svg2png a.svg writes a PNG next to the SVG" {
	bats_run_zsh "svg2png $BATS_TMP_DIR/a.svg"
	[[ "$status" -eq 0 ]]
	[[ "$(file --brief --mime-type "$BATS_TMP_DIR/a.png")" == "image/png" ]]
}

@test "svg2png skips an existing PNG" {
	echo "existing" >"$BATS_TMP_DIR/a.png"
	bats_run_zsh "svg2png $BATS_TMP_DIR/a.svg"
	[[ "$status" -eq 0 ]]
	[[ "$(cat "$BATS_TMP_DIR/a.png")" == "existing" ]]
}

@test "svg2png --force overwrites an existing PNG" {
	echo "existing" >"$BATS_TMP_DIR/a.png"
	bats_run_zsh "svg2png --force $BATS_TMP_DIR/a.svg"
	[[ "$status" -eq 0 ]]
	[[ "$(file --brief --mime-type "$BATS_TMP_DIR/a.png")" == "image/png" ]]
}

@test "svg2png leaves no PNG after a corrupted SVG" {
	echo "not an svg" >"$BATS_TMP_DIR/bad.svg"
	bats_run_zsh "svg2png $BATS_TMP_DIR/bad.svg"
	[[ "$status" -eq 1 ]]
	[[ ! -e "$BATS_TMP_DIR/bad.png" ]]
}
