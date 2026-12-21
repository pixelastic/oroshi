bats_load_library 'helper'

setup() {
	bats_tmp_dir
	touch "$BATS_TMP_DIR/a.wav" "$BATS_TMP_DIR/b.wav" "$BATS_TMP_DIR/c.mp3"

	# subtitle-generate logs its arguments
	subtitle-generate() { echo "$*" >>"$BATS_TMP_DIR/generate-calls"; }
	bats_mock subtitle-generate
}

@test "forwards its files and flags to subtitle-generate" {
	bats_run_zsh "wav2srt --force --french $BATS_TMP_DIR/a.wav $BATS_TMP_DIR/b.wav"
	[[ "$status" -eq 0 ]]
	[[ "$(<"$BATS_TMP_DIR/generate-calls")" == "--force --french $BATS_TMP_DIR/a.wav $BATS_TMP_DIR/b.wav" ]]
}

@test "accepts an uppercase extension" {
	touch "$BATS_TMP_DIR/d.WAV"
	bats_run_zsh "wav2srt $BATS_TMP_DIR/d.WAV"
	[[ "$status" -eq 0 ]]
}

@test "fails on an input with another extension" {
	bats_run_zsh "wav2srt $BATS_TMP_DIR/a.wav $BATS_TMP_DIR/c.mp3"
	[[ "$status" -eq 1 ]]
	[[ "$output" == *"c.mp3 is not a .wav file"* ]]
}

@test "does not call subtitle-generate on an input with another extension" {
	bats_run_zsh "wav2srt $BATS_TMP_DIR/a.wav $BATS_TMP_DIR/c.mp3"
	[[ ! -e "$BATS_TMP_DIR/generate-calls" ]]
}
