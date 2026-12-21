bats_load_library 'helper'

setup() {
	bats_tmp_dir
	touch "$BATS_TMP_DIR/a.mp3" "$BATS_TMP_DIR/b.mp3" "$BATS_TMP_DIR/c.wav"

	# subtitle-generate logs its arguments
	subtitle-generate() { echo "$*" >>"$BATS_TMP_DIR/generate-calls"; }
	bats_mock subtitle-generate
}

@test "forwards its files and flags to subtitle-generate" {
	bats_run_zsh "mp32srt --force --french $BATS_TMP_DIR/a.mp3 $BATS_TMP_DIR/b.mp3"
	[[ "$status" -eq 0 ]]
	[[ "$(<"$BATS_TMP_DIR/generate-calls")" == "--force --french $BATS_TMP_DIR/a.mp3 $BATS_TMP_DIR/b.mp3" ]]
}

@test "accepts an uppercase extension" {
	touch "$BATS_TMP_DIR/d.MP3"
	bats_run_zsh "mp32srt $BATS_TMP_DIR/d.MP3"
	[[ "$status" -eq 0 ]]
}

@test "fails on an input with another extension" {
	bats_run_zsh "mp32srt $BATS_TMP_DIR/a.mp3 $BATS_TMP_DIR/c.wav"
	[[ "$status" -eq 1 ]]
	[[ "$output" == *"c.wav is not a .mp3 file"* ]]
}

@test "does not call subtitle-generate on an input with another extension" {
	bats_run_zsh "mp32srt $BATS_TMP_DIR/a.mp3 $BATS_TMP_DIR/c.wav"
	[[ ! -e "$BATS_TMP_DIR/generate-calls" ]]
}
