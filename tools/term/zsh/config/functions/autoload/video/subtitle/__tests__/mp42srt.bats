bats_load_library 'helper'

setup() {
	bats_tmp_dir
	touch "$BATS_TMP_DIR/a.mp4" "$BATS_TMP_DIR/b.mp4" "$BATS_TMP_DIR/c.mkv"

	# subtitle-generate logs its arguments, and writes its --output file
	subtitle-generate() {
		echo "$*" >>"$BATS_TMP_DIR/generate-calls"
		echo "subtitle" >"${@[-2]}"
	}
	bats_mock subtitle-generate
}

@test "writes the srt next to each source" {
	bats_run_zsh "mp42srt $BATS_TMP_DIR/a.mp4 $BATS_TMP_DIR/b.mp4"
	[[ "$status" -eq 0 ]]
	[[ "$(<"$BATS_TMP_DIR/a.srt")" == "subtitle" ]]
	[[ "$(<"$BATS_TMP_DIR/b.srt")" == "subtitle" ]]
}

@test "passes the language flag to subtitle-generate" {
	bats_run_zsh "mp42srt --french $BATS_TMP_DIR/a.mp4"
	[[ "$status" -eq 0 ]]
	[[ "$(<"$BATS_TMP_DIR/generate-calls")" == "--french --output "*"/a.mp4" ]]
}

@test "fails on an input with another extension, before any transcription" {
	bats_run_zsh "mp42srt $BATS_TMP_DIR/a.mp4 $BATS_TMP_DIR/c.mkv"
	[[ "$status" -eq 1 ]]
	[[ "$output" == *"c.mkv is not a .mp4 file"* ]]
	[[ ! -e "$BATS_TMP_DIR/generate-calls" ]]
}
