bats_load_library 'helper'

setup() {
	bats_tmp_dir
	ffmpeg \
		-loglevel error \
		-f lavfi \
		-i "testsrc=duration=1:size=64x48:rate=10" \
		-f lavfi \
		-i "sine=duration=1" \
		"$BATS_TMP_DIR/a.mp4"
}

# Print the codec of every stream of the output
codec() {
	ffprobe \
		-loglevel error \
		-show_entries stream=codec_name \
		-of csv=p=0 \
		"$BATS_TMP_DIR/a.mp3"
}

@test "mp42mp3 writes an MP3 next to the MP4" {
	bats_run_zsh "mp42mp3 $BATS_TMP_DIR/a.mp4"
	[[ "$status" -eq 0 ]]
	[[ "$(codec)" == "mp3" ]]
}

@test "mp42mp3 skips an existing MP3" {
	echo "stale" >"$BATS_TMP_DIR/a.mp3"
	bats_run_zsh "mp42mp3 $BATS_TMP_DIR/a.mp4 </dev/null"
	[[ "$status" -eq 0 ]]
	[[ "$(cat "$BATS_TMP_DIR/a.mp3")" == "stale" ]]
	[[ "$output" == *"Pass --force"* ]]
}

@test "mp42mp3 --force overwrites an existing MP3" {
	echo "stale" >"$BATS_TMP_DIR/a.mp3"
	bats_run_zsh "mp42mp3 --force $BATS_TMP_DIR/a.mp4"
	[[ "$status" -eq 0 ]]
	[[ "$(cat "$BATS_TMP_DIR/a.mp3")" != "stale" ]]
}
