bats_load_library 'helper'

setup() {
	bats_tmp_dir
	touch "$BATS_TMP_DIR/a.mkv" "$BATS_TMP_DIR/b.mkv" "$BATS_TMP_DIR/c.mp4"

	# video-subtitle-extract logs its arguments, and writes its --output file
	# It has no track for any file named b.mkv
	video-subtitle-extract() {
		echo "$*" >>"$BATS_TMP_DIR/extract-calls"
		[[ "$*" == *b.mkv ]] && return 2
		[[ "$*" == *broken.mkv ]] && return 1
		echo "extracted" >"${@[-2]}"
	}
	# subtitle-generate logs its arguments, and writes its --output file
	subtitle-generate() {
		echo "$*" >>"$BATS_TMP_DIR/generate-calls"
		echo "generated" >"${@[-2]}"
	}
	bats_mock video-subtitle-extract subtitle-generate
}

@test "extracts a track without generating" {
	bats_run_zsh "mkv2srt $BATS_TMP_DIR/a.mkv"
	[[ "$status" -eq 0 ]]
	[[ "$(<"$BATS_TMP_DIR/a.srt")" == "extracted" ]]
	[[ ! -e "$BATS_TMP_DIR/generate-calls" ]]
}

@test "prints a notice and generates when there is no track" {
	bats_run_zsh "mkv2srt $BATS_TMP_DIR/b.mkv"
	[[ "$status" -eq 0 ]]
	[[ "$output" == *"b.mkv"*"transcribed"* ]]
	[[ "$(<"$BATS_TMP_DIR/b.srt")" == "generated" ]]
}

@test "passes the language flag to both commands" {
	bats_run_zsh "mkv2srt --english $BATS_TMP_DIR/b.mkv"
	[[ "$status" -eq 0 ]]
	[[ "$(<"$BATS_TMP_DIR/extract-calls")" == "--english --output "*"/b.mkv" ]]
	[[ "$(<"$BATS_TMP_DIR/generate-calls")" == "--english --output "*"/b.mkv" ]]
}

@test "prints the srt with --stdout" {
	bats_run_zsh "mkv2srt --stdout $BATS_TMP_DIR/a.mkv"
	[[ "$status" -eq 0 ]]
	[[ "$output" == "extracted" ]]
	[[ ! -e "$BATS_TMP_DIR/a.srt" ]]
}

@test "stops the batch without a fallback on another extraction failure" {
	touch "$BATS_TMP_DIR/broken.mkv"
	bats_run_zsh "mkv2srt $BATS_TMP_DIR/broken.mkv $BATS_TMP_DIR/a.mkv"
	[[ "$status" -eq 1 ]]
	[[ ! -e "$BATS_TMP_DIR/generate-calls" ]]
	[[ ! -e "$BATS_TMP_DIR/a.srt" ]]
}

@test "fails when generation fails" {
	subtitle-generate() { return 1; }
	bats_mock subtitle-generate
	bats_run_zsh "mkv2srt $BATS_TMP_DIR/b.mkv $BATS_TMP_DIR/a.mkv"
	[[ "$status" -eq 1 ]]
	[[ ! -e "$BATS_TMP_DIR/b.srt" ]]
	[[ ! -e "$BATS_TMP_DIR/a.srt" ]]
}

@test "fails on an input with another extension" {
	bats_run_zsh "mkv2srt $BATS_TMP_DIR/c.mp4"
	[[ "$status" -eq 1 ]]
	[[ "$output" == *"c.mp4 is not a .mkv file"* ]]
	[[ ! -e "$BATS_TMP_DIR/extract-calls" ]]
}

@test "overwrites an existing srt with --force" {
	echo "old" >"$BATS_TMP_DIR/a.srt"
	bats_run_zsh "mkv2srt --force $BATS_TMP_DIR/a.mkv"
	[[ "$status" -eq 0 ]]
	[[ "$(<"$BATS_TMP_DIR/a.srt")" == "extracted" ]]
}

@test "writes the srt at the --output path" {
	bats_run_zsh "mkv2srt --output $BATS_TMP_DIR/other.srt $BATS_TMP_DIR/b.mkv"
	[[ "$status" -eq 0 ]]
	[[ "$(<"$BATS_TMP_DIR/other.srt")" == "generated" ]]
	[[ ! -e "$BATS_TMP_DIR/b.srt" ]]
}
