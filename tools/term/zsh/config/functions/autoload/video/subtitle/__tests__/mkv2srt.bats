bats_load_library 'helper'

setup() {
	bats_tmp_dir
	touch "$BATS_TMP_DIR/a.mkv" "$BATS_TMP_DIR/b.mkv" "$BATS_TMP_DIR/c.mp4"

	# video-subtitle-extract logs its arguments, and has no track for any file named b.mkv
	video-subtitle-extract() {
		echo "$*" >>"$BATS_TMP_DIR/extract-calls"
		[[ "$*" == *b.mkv ]] && return 2
		[[ "$*" == *exists.mkv ]] && return 1
		return 0
	}
	# subtitle-generate logs its arguments
	subtitle-generate() { echo "$*" >>"$BATS_TMP_DIR/generate-calls"; }
	bats_mock video-subtitle-extract subtitle-generate
}

@test "extracts a track without generating" {
	bats_run_zsh "mkv2srt $BATS_TMP_DIR/a.mkv"
	[[ "$status" -eq 0 ]]
	[[ "$(<"$BATS_TMP_DIR/extract-calls")" == "$BATS_TMP_DIR/a.mkv" ]]
	[[ ! -e "$BATS_TMP_DIR/generate-calls" ]]
}

@test "prints a notice and generates when there is no track" {
	bats_run_zsh "mkv2srt --french $BATS_TMP_DIR/b.mkv"
	[[ "$status" -eq 0 ]]
	[[ "$output" == *"b.mkv"*"transcribed"* ]]
	[[ "$(<"$BATS_TMP_DIR/generate-calls")" == "--french $BATS_TMP_DIR/b.mkv" ]]
}

@test "passes the same flags to both commands" {
	bats_run_zsh "mkv2srt --english --force $BATS_TMP_DIR/a.mkv $BATS_TMP_DIR/b.mkv"
	[[ "$status" -eq 0 ]]
	[[ "$(<"$BATS_TMP_DIR/extract-calls")" == "--english --force $BATS_TMP_DIR/a.mkv"$'\n'"--english --force $BATS_TMP_DIR/b.mkv" ]]
	[[ "$(<"$BATS_TMP_DIR/generate-calls")" == "--english --force $BATS_TMP_DIR/b.mkv" ]]
}

@test "mixes extraction and generation in a batch" {
	bats_run_zsh "mkv2srt $BATS_TMP_DIR/b.mkv $BATS_TMP_DIR/a.mkv"
	[[ "$status" -eq 0 ]]
	[[ "$(<"$BATS_TMP_DIR/generate-calls")" == "$BATS_TMP_DIR/b.mkv" ]]
	[[ "$(<"$BATS_TMP_DIR/extract-calls")" == "$BATS_TMP_DIR/b.mkv"$'\n'"$BATS_TMP_DIR/a.mkv" ]]
}

@test "fails without a fallback on another extraction failure" {
	touch "$BATS_TMP_DIR/exists.mkv"
	bats_run_zsh "mkv2srt $BATS_TMP_DIR/exists.mkv $BATS_TMP_DIR/a.mkv"
	[[ "$status" -eq 1 ]]
	[[ ! -e "$BATS_TMP_DIR/generate-calls" ]]
	[[ "$(<"$BATS_TMP_DIR/extract-calls")" == "$BATS_TMP_DIR/exists.mkv" ]]
}

@test "fails when generation fails" {
	subtitle-generate() { return 1; }
	bats_mock subtitle-generate
	bats_run_zsh "mkv2srt $BATS_TMP_DIR/b.mkv $BATS_TMP_DIR/a.mkv"
	[[ "$status" -eq 1 ]]
	[[ "$(<"$BATS_TMP_DIR/extract-calls")" == "$BATS_TMP_DIR/b.mkv" ]]
}

@test "fails on a missing input" {
	bats_run_zsh "mkv2srt $BATS_TMP_DIR/missing.mkv"
	[[ "$status" -eq 1 ]]
	[[ "$output" == *"missing.mkv does not exist"* ]]
}

@test "fails on an input with another extension" {
	bats_run_zsh "mkv2srt $BATS_TMP_DIR/c.mp4"
	[[ "$status" -eq 1 ]]
	[[ "$output" == *"c.mp4 is not a .mkv file"* ]]
	[[ ! -e "$BATS_TMP_DIR/extract-calls" ]]
}
