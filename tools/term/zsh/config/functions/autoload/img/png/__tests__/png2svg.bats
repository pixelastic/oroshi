bats_load_library 'helper'

setup() {
	bats_disable_worktree_aware
	bats_tmp_dir
	# Two flat colors on a transparent background
	magick -size 40x20 xc:none \
		-fill red -draw "rectangle 2,2 17,17" \
		-fill blue -draw "rectangle 22,2 37,17" \
		"$BATS_TMP_DIR/a.png"
}

@test "png2svg a.png writes an SVG with at least two distinct fill colors" {
	bats_run_zsh "png2svg $BATS_TMP_DIR/a.png"
	[[ "$status" -eq 0 ]]
	[[ -s "$BATS_TMP_DIR/a.svg" ]]
	local colors=$(grep --only-matching --extended-regexp 'fill="#[0-9a-fA-F]{6}"' "$BATS_TMP_DIR/a.svg" | sort --unique | wc --lines)
	[[ "$colors" -ge 2 ]]
}

@test "png2svg leaves no SVG after a corrupted PNG" {
	echo "not a png" >"$BATS_TMP_DIR/bad.png"
	bats_run_zsh "png2svg $BATS_TMP_DIR/bad.png"
	[[ "$status" -eq 1 ]]
	[[ ! -e "$BATS_TMP_DIR/bad.svg" ]]
}

@test "png2svg skips an existing SVG" {
	echo "existing" >"$BATS_TMP_DIR/a.svg"
	bats_run_zsh "png2svg $BATS_TMP_DIR/a.png"
	[[ "$status" -eq 0 ]]
	[[ "$(cat "$BATS_TMP_DIR/a.svg")" == "existing" ]]
}

@test "png2svg --force overwrites an existing SVG" {
	echo "existing" >"$BATS_TMP_DIR/a.svg"
	bats_run_zsh "png2svg --force $BATS_TMP_DIR/a.png"
	[[ "$status" -eq 0 ]]
	[[ "$(cat "$BATS_TMP_DIR/a.svg")" != "existing" ]]
}

@test "png2svg fails on a non-PNG input" {
	magick -size 10x10 xc:green "$BATS_TMP_DIR/c.gif"
	bats_run_zsh "png2svg $BATS_TMP_DIR/c.gif"
	[[ "$status" -eq 1 ]]
	[[ ! -e "$BATS_TMP_DIR/c.svg" ]]
}

@test "png2svg --stdout prints the SVG and writes no file" {
	bats_run_zsh "png2svg --stdout $BATS_TMP_DIR/a.png"
	[[ "$status" -eq 0 ]]
	[[ "$output" == *"<svg"* ]]
	[[ ! -e "$BATS_TMP_DIR/a.svg" ]]
}
