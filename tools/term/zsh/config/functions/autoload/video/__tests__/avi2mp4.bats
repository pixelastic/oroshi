bats_load_library 'helper'

setup() {
	bats_tmp_dir
	# Same codecs as the old camera and TV captures: MPEG-4 Part 2 and pcm_u8
	ffmpeg \
		-loglevel error \
		-f lavfi \
		-i "testsrc=duration=1:size=64x48:rate=10" \
		-f lavfi \
		-i "sine=duration=1" \
		-codec:v mpeg4 \
		-codec:a pcm_u8 \
		"$BATS_TMP_DIR/a.avi"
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

@test "avi2mp4 writes an H.264 and AAC MP4 next to the AVI" {
	bats_run_zsh "avi2mp4 $BATS_TMP_DIR/a.avi"
	[[ "$status" -eq 0 ]]
	[[ "$(codec v)" == "h264" ]]
	[[ "$(codec a)" == "aac" ]]
}
