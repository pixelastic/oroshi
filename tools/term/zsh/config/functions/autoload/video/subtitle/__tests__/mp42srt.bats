bats_load_library 'helper'

setup() {
	bats_tmp_dir
	touch "$BATS_TMP_DIR/a.mp4" "$BATS_TMP_DIR/b.mp4" "$BATS_TMP_DIR/c.mkv"

	# subtitle-generate logs its arguments
	subtitle-generate() { echo "$*" >>"$BATS_TMP_DIR/generate-calls"; }
	bats_mock subtitle-generate
}

@test "forwards its files and flags to subtitle-generate" {
	bats_run_zsh "mp42srt --force --french $BATS_TMP_DIR/a.mp4 $BATS_TMP_DIR/b.mp4"
	[[ "$status" -eq 0 ]]
	[[ "$(<"$BATS_TMP_DIR/generate-calls")" == "--force --french $BATS_TMP_DIR/a.mp4 $BATS_TMP_DIR/b.mp4" ]]
}

@test "accepts an uppercase extension" {
	touch "$BATS_TMP_DIR/d.MP4"
	bats_run_zsh "mp42srt $BATS_TMP_DIR/d.MP4"
	[[ "$status" -eq 0 ]]
}

@test "fails on an input with another extension" {
	bats_run_zsh "mp42srt $BATS_TMP_DIR/a.mp4 $BATS_TMP_DIR/c.mkv"
	[[ "$status" -eq 1 ]]
	[[ "$output" == *"c.mkv is not a .mp4 file"* ]]
}

@test "does not call subtitle-generate on an input with another extension" {
	bats_run_zsh "mp42srt $BATS_TMP_DIR/a.mp4 $BATS_TMP_DIR/c.mkv"
	[[ ! -e "$BATS_TMP_DIR/generate-calls" ]]
}
