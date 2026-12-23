bats_load_library 'helper'

setup() {
	bats_tmp_dir
	# One second of test pattern with a tone, with odd dimensions
	ffmpeg \
		-loglevel error \
		-f lavfi \
		-i "testsrc=duration=1:size=65x49:rate=10" \
		-f lavfi \
		-i "sine=duration=1" \
		-codec:v mpeg4 \
		-codec:a pcm_u8 \
		"$BATS_TMP_DIR/a.avi"
}

# Print one property of the first stream of a type (v or a)
probe() {
	ffprobe \
		-loglevel error \
		-select_streams "$1:0" \
		-show_entries "stream=$2" \
		-of csv=p=0 \
		"$BATS_TMP_DIR/a.mp4"
}

@test "video-convert writes H.264 video in yuv420p for an MP4" {
	bats_run_zsh "video-convert $BATS_TMP_DIR/a.avi $BATS_TMP_DIR/a.mp4"
	[[ "$status" -eq 0 ]]
	[[ "$(probe v codec_name)" == "h264" ]]
	[[ "$(probe v pix_fmt)" == "yuv420p" ]]
}

@test "video-convert writes AAC audio for an MP4" {
	bats_run_zsh "video-convert $BATS_TMP_DIR/a.avi $BATS_TMP_DIR/a.mp4"
	[[ "$(probe a codec_name)" == "aac" ]]
}

@test "video-convert crops odd dimensions to even ones" {
	bats_run_zsh "video-convert $BATS_TMP_DIR/a.avi $BATS_TMP_DIR/a.mp4"
	[[ "$status" -eq 0 ]]
	[[ "$(probe v width,height)" == "64,48" ]]
}

@test "video-convert puts the MP4 index before the data" {
	bats_run_zsh "video-convert $BATS_TMP_DIR/a.avi $BATS_TMP_DIR/a.mp4"
	local atoms="$(grep --only-matching --text 'moov\|mdat' "$BATS_TMP_DIR/a.mp4")"
	[[ "${atoms%%$'\n'*}" == "moov" ]]
}
