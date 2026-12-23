bats_load_library 'helper'

setup() {
	bats_tmp_dir
	# Codecs that differ from the defaults of an MP4, so a re-encode shows
	ffmpeg \
		-loglevel error \
		-f lavfi \
		-i "testsrc=duration=1:size=64x48:rate=10" \
		-f lavfi \
		-i "sine=duration=1" \
		-codec:v mpeg4 \
		-codec:a libmp3lame \
		"$BATS_TMP_DIR/a.mkv"
}

# Print the codec of the first stream of a type (v or a)
codec() {
	ffprobe \
		-loglevel error \
		-select_streams "$1:0" \
		-show_entries stream=codec_name \
		-of csv=p=0 \
		"$BATS_TMP_DIR/a.mp4"
}

@test "mkv2mp4 writes an MP4 with the same codecs next to the MKV" {
	bats_run_zsh "mkv2mp4 $BATS_TMP_DIR/a.mkv"
	[[ "$status" -eq 0 ]]
	[[ "$(codec v)" == "mpeg4" ]]
	[[ "$(codec a)" == "mp3" ]]
}

@test "mkv2mp4 fails on a file that is not an MKV" {
	cp "$BATS_TMP_DIR/a.mkv" "$BATS_TMP_DIR/b.webm"
	bats_run_zsh "mkv2mp4 $BATS_TMP_DIR/b.webm"
	[[ "$status" -eq 1 ]]
	[[ ! -e "$BATS_TMP_DIR/b.mp4" ]]
}

@test "mkv2mp4 leaves no MP4 after a corrupted video" {
	echo "not a video" >"$BATS_TMP_DIR/bad.mkv"
	bats_run_zsh "mkv2mp4 $BATS_TMP_DIR/bad.mkv"
	[[ "$status" -eq 1 ]]
	[[ ! -e "$BATS_TMP_DIR/bad.mp4" ]]
}

@test "mkv2mp4 skips an existing MP4" {
	echo "existing" >"$BATS_TMP_DIR/a.mp4"
	bats_run_zsh "mkv2mp4 $BATS_TMP_DIR/a.mkv"
	[[ "$status" -eq 0 ]]
	[[ "$(cat "$BATS_TMP_DIR/a.mp4")" == "existing" ]]
}
