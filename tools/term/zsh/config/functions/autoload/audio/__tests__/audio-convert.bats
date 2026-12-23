bats_load_library 'helper'

setup() {
	bats_tmp_dir
	# One second of true stereo noise with a video track, so the bitrate shows the
	# quality and the video has to be dropped
	ffmpeg \
		-loglevel error \
		-f lavfi \
		-i "testsrc=duration=1:size=64x48:rate=10" \
		-f lavfi \
		-i "anoisesrc=duration=1:sample_rate=44100:seed=1" \
		-f lavfi \
		-i "anoisesrc=duration=1:sample_rate=44100:seed=2" \
		-filter_complex "[1:a][2:a]amerge=inputs=2[stereo]" \
		-map 0:v \
		-map "[stereo]" \
		-codec:v mpeg4 \
		-codec:a pcm_s16le \
		"$BATS_TMP_DIR/a.avi"
}

# Print one property of every stream of the output
probe() {
	ffprobe \
		-loglevel error \
		-show_entries "stream=$1" \
		-of csv=p=0 \
		"$BATS_TMP_DIR/a.mp3"
}

@test "audio-convert writes MP3 audio" {
	bats_run_zsh "audio-convert $BATS_TMP_DIR/a.avi $BATS_TMP_DIR/a.mp3"
	[[ "$status" -eq 0 ]]
	[[ "$(probe codec_name)" == "mp3" ]]
}

@test "audio-convert drops the video" {
	bats_run_zsh "audio-convert $BATS_TMP_DIR/a.avi $BATS_TMP_DIR/a.mp3"
	[[ "$(probe codec_type)" == "audio" ]]
}

@test "audio-convert writes a high-quality MP3" {
	bats_run_zsh "audio-convert $BATS_TMP_DIR/a.avi $BATS_TMP_DIR/a.mp3"
	[[ "$(probe bit_rate)" -gt 180000 ]]
}
