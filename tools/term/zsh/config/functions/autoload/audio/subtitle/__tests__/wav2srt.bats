bats_load_library 'helper'

setup() {
	bats_tmp_dir
	touch "$BATS_TMP_DIR/a.wav" "$BATS_TMP_DIR/b.wav" "$BATS_TMP_DIR/c.mp3"

	# subtitle-generate logs its arguments, and writes its --output file
	subtitle-generate() {
		echo "$*" >>"$BATS_TMP_DIR/generate-calls"
		echo "subtitle" >"${@[-2]}"
	}
	bats_mock subtitle-generate
}

@test "writes the srt next to each source" {
	bats_run_zsh "wav2srt $BATS_TMP_DIR/a.wav $BATS_TMP_DIR/b.wav"
	[[ "$status" -eq 0 ]]
	[[ "$(<"$BATS_TMP_DIR/a.srt")" == "subtitle" ]]
	[[ "$(<"$BATS_TMP_DIR/b.srt")" == "subtitle" ]]
}

@test "passes the language flag to subtitle-generate" {
	bats_run_zsh "wav2srt --french $BATS_TMP_DIR/a.wav"
	[[ "$status" -eq 0 ]]
	[[ "$(<"$BATS_TMP_DIR/generate-calls")" == "--french --output "*"/a.wav" ]]
}

@test "fails on an input with another extension, before any transcription" {
	bats_run_zsh "wav2srt $BATS_TMP_DIR/a.wav $BATS_TMP_DIR/c.mp3"
	[[ "$status" -eq 1 ]]
	[[ "$output" == *"c.mp3 is not a .wav file"* ]]
	[[ ! -e "$BATS_TMP_DIR/generate-calls" ]]
}
