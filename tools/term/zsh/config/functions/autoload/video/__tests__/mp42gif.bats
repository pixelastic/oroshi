bats_load_library 'helper'

setup() {
	bats_disable_worktree_aware
	bats_tmp_dir
	# One second of test pattern
	ffmpeg \
		-loglevel error \
		-f lavfi \
		-i "testsrc=duration=1:size=64x48:rate=10" \
		-pix_fmt yuv420p \
		"$BATS_TMP_DIR/a.mp4"
}

@test "mp42gif a.mp4 writes a GIF next to the video" {
	bats_run_zsh "mp42gif $BATS_TMP_DIR/a.mp4"
	[[ "$status" -eq 0 ]]
	[[ "$(file --brief --mime-type "$BATS_TMP_DIR/a.gif")" == "image/gif" ]]
}

@test "mp42gif leaves no GIF after a corrupted video" {
	echo "not a video" >"$BATS_TMP_DIR/bad.mp4"
	bats_run_zsh "mp42gif $BATS_TMP_DIR/bad.mp4"
	[[ "$status" -eq 1 ]]
	[[ ! -e "$BATS_TMP_DIR/bad.gif" ]]
	[[ -z "$(find "$BATS_TMP_DIR" -name "*tmp-*")" ]]
}

@test "mp42gif skips an existing GIF" {
	echo "existing" >"$BATS_TMP_DIR/a.gif"
	bats_run_zsh "mp42gif $BATS_TMP_DIR/a.mp4"
	[[ "$status" -eq 0 ]]
	[[ "$(cat "$BATS_TMP_DIR/a.gif")" == "existing" ]]
}

@test "mp42gif --force overwrites an existing GIF" {
	echo "existing" >"$BATS_TMP_DIR/a.gif"
	bats_run_zsh "mp42gif --force $BATS_TMP_DIR/a.mp4"
	[[ "$status" -eq 0 ]]
	[[ "$(file --brief --mime-type "$BATS_TMP_DIR/a.gif")" == "image/gif" ]]
}

@test "mp42gif writes a GIF without the compressed mark of the video" {
	ffmpeg \
		-loglevel error \
		-i "$BATS_TMP_DIR/a.mp4" \
		-metadata comment=oroshi_compressed \
		"$BATS_TMP_DIR/marked.mp4"
	bats_run_zsh "mp42gif $BATS_TMP_DIR/marked.mp4"
	[[ "$status" -eq 0 ]]
	[[ "$(exiftool -s3 -Comment "$BATS_TMP_DIR/marked.gif")" == "" ]]
}
