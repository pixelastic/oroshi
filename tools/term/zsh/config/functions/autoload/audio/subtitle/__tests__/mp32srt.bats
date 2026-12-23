bats_load_library 'helper'

setup() {
	bats_tmp_dir
	touch "$BATS_TMP_DIR/a.mp3" "$BATS_TMP_DIR/b.mp3" "$BATS_TMP_DIR/c.wav"

	# subtitle-generate logs its arguments, and writes its --output file
	subtitle-generate() {
		echo "$*" >>"$BATS_TMP_DIR/generate-calls"
		echo "subtitle" >"${@[-2]}"
	}
	bats_mock subtitle-generate
}

@test "writes the srt next to each source" {
	bats_run_zsh "mp32srt $BATS_TMP_DIR/a.mp3 $BATS_TMP_DIR/b.mp3"
	[[ "$status" -eq 0 ]]
	[[ "$(<"$BATS_TMP_DIR/a.srt")" == "subtitle" ]]
	[[ "$(<"$BATS_TMP_DIR/b.srt")" == "subtitle" ]]
}

@test "passes the language flag to subtitle-generate" {
	bats_run_zsh "mp32srt --french $BATS_TMP_DIR/a.mp3"
	[[ "$status" -eq 0 ]]
	[[ "$(<"$BATS_TMP_DIR/generate-calls")" == "--french --output "*"/a.mp3" ]]
}

@test "fails on an input with another extension, before any transcription" {
	bats_run_zsh "mp32srt $BATS_TMP_DIR/a.mp3 $BATS_TMP_DIR/c.wav"
	[[ "$status" -eq 1 ]]
	[[ "$output" == *"c.wav is not a .mp3 file"* ]]
	[[ ! -e "$BATS_TMP_DIR/generate-calls" ]]
}

@test "keeps an existing srt without --force" {
	echo "old" >"$BATS_TMP_DIR/a.srt"
	bats_run_zsh "mp32srt $BATS_TMP_DIR/a.mp3"
	[[ "$status" -eq 0 ]]
	[[ "$(<"$BATS_TMP_DIR/a.srt")" == "old" ]]
}

@test "overwrites an existing srt with --force" {
	echo "old" >"$BATS_TMP_DIR/a.srt"
	bats_run_zsh "mp32srt --force $BATS_TMP_DIR/a.mp3"
	[[ "$status" -eq 0 ]]
	[[ "$(<"$BATS_TMP_DIR/a.srt")" == "subtitle" ]]
}

@test "writes the srt at the --output path" {
	bats_run_zsh "mp32srt --english --output $BATS_TMP_DIR/other.srt $BATS_TMP_DIR/a.mp3"
	[[ "$status" -eq 0 ]]
	[[ "$(<"$BATS_TMP_DIR/other.srt")" == "subtitle" ]]
	[[ ! -e "$BATS_TMP_DIR/a.srt" ]]
}

@test "prints the srt with --stdout" {
	bats_run_zsh "mp32srt --stdout $BATS_TMP_DIR/a.mp3"
	[[ "$status" -eq 0 ]]
	[[ "$output" == "subtitle" ]]
	[[ ! -e "$BATS_TMP_DIR/a.srt" ]]
}

@test "stops the batch on the first failure" {
	subtitle-generate() {
		echo "$*" >>"$BATS_TMP_DIR/generate-calls"
		return 1
	}
	bats_mock subtitle-generate
	bats_run_zsh "mp32srt $BATS_TMP_DIR/a.mp3 $BATS_TMP_DIR/b.mp3"
	[[ "$status" -eq 1 ]]
	[[ "$(wc --lines <"$BATS_TMP_DIR/generate-calls")" == "1" ]]
	[[ ! -e "$BATS_TMP_DIR/a.srt" ]]
}
