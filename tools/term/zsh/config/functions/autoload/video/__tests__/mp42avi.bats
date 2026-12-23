bats_load_library 'helper'

setup() {
	bats_tmp_dir
	# Codecs that differ from the defaults of an AVI, so a re-encode shows
	ffmpeg \
		-loglevel error \
		-f lavfi \
		-i "testsrc=duration=1:size=64x48:rate=10" \
		-f lavfi \
		-i "sine=duration=1" \
		-codec:v mjpeg \
		-pix_fmt yuvj420p \
		-codec:a aac \
		"$BATS_TMP_DIR/a.mp4"
}

# Print the codec of the first stream of a type (v or a)
codec() {
	ffprobe \
		-loglevel error \
		-select_streams "$1:0" \
		-show_entries stream=codec_name \
		-of csv=p=0 \
		"$BATS_TMP_DIR/a.avi"
}

@test "mp42avi writes an AVI with the same codecs next to the MP4" {
	bats_run_zsh "mp42avi $BATS_TMP_DIR/a.mp4"
	[[ "$status" -eq 0 ]]
	[[ "$(codec v)" == "mjpeg" ]]
	[[ "$(codec a)" == "aac" ]]
}

@test "mp42avi fails on a file that is not an MP4" {
	cp "$BATS_TMP_DIR/a.mp4" "$BATS_TMP_DIR/b.mov"
	bats_run_zsh "mp42avi $BATS_TMP_DIR/b.mov"
	[[ "$status" -eq 1 ]]
	[[ ! -e "$BATS_TMP_DIR/b.avi" ]]
}

@test "mp42avi leaves no AVI after a corrupted video" {
	echo "not a video" >"$BATS_TMP_DIR/bad.mp4"
	bats_run_zsh "mp42avi $BATS_TMP_DIR/bad.mp4"
	[[ "$status" -eq 1 ]]
	[[ ! -e "$BATS_TMP_DIR/bad.avi" ]]
}

@test "mp42avi skips an existing AVI" {
	echo "existing" >"$BATS_TMP_DIR/a.avi"
	bats_run_zsh "mp42avi $BATS_TMP_DIR/a.mp4"
	[[ "$status" -eq 0 ]]
	[[ "$(cat "$BATS_TMP_DIR/a.avi")" == "existing" ]]
}
