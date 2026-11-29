bats_load_library 'helper'

# Replaces ffs. The fake logs its arguments, fails when FAKE_FAIL is set, writes
# "synced" to the --srtout path and logs a score like ffsubsync does.
setup() {
	bats_tmp_dir
	export FAKE_CALLS="$BATS_TMP_DIR/calls"
	ffs() {
		print -- "$@" >>"$FAKE_CALLS"
		print -u2 -- "INFO - score: 1234.567"
		if [[ -n "$FAKE_FAIL" ]]; then
			print -u2 -- "ffs exploded"
			return 1
		fi
		local args=("$@")
		local outputIndex="${args[(i)--srtout]}"
		print -- "synced" >"${args[outputIndex + 1]}"
	}
	bats_mock ffs
	printf '1\n00:00:01,000 --> 00:00:02,000\nHello\n' >"$BATS_TMP_DIR/movie.srt"
	touch "$BATS_TMP_DIR/movie.mkv"
}

@test "replaces the SRT with the output of ffs" {
	bats_run_zsh "subtitle-sync $BATS_TMP_DIR/movie.srt"
	[[ "$status" -eq 0 ]]
	[[ "$(<"$BATS_TMP_DIR/movie.srt")" == "synced" ]]
}

@test "keeps the original SRT when ffs fails" {
	export FAKE_FAIL=1
	bats_run_zsh "subtitle-sync $BATS_TMP_DIR/movie.srt"
	[[ "$status" -ne 0 ]]
	[[ "$(<"$BATS_TMP_DIR/movie.srt")" == $'1\n00:00:01,000 --> 00:00:02,000\nHello' ]]
}

@test "leaves no temporary file next to the SRT when ffs fails" {
	export FAKE_FAIL=1
	bats_run_zsh "subtitle-sync $BATS_TMP_DIR/movie.srt"
	[[ "$(ls "$BATS_TMP_DIR")" == $'calls\nmock.zsh\nmovie.mkv\nmovie.srt' ]]
}

@test "defaults --video to the sibling video with the same base name" {
	bats_run_zsh "subtitle-sync $BATS_TMP_DIR/movie.srt"
	[[ "$(<"$FAKE_CALLS")" == "$BATS_TMP_DIR/movie.mkv "* ]]
}

@test "finds a sibling mp4 video" {
	rm "$BATS_TMP_DIR/movie.mkv"
	touch "$BATS_TMP_DIR/movie.mp4"
	bats_run_zsh "subtitle-sync $BATS_TMP_DIR/movie.srt"
	[[ "$status" -eq 0 ]]
	[[ "$(<"$FAKE_CALLS")" == "$BATS_TMP_DIR/movie.mp4 "* ]]
}

@test "uses the video passed with --video" {
	touch "$BATS_TMP_DIR/other.mkv"
	bats_run_zsh "subtitle-sync $BATS_TMP_DIR/movie.srt --video $BATS_TMP_DIR/other.mkv"
	[[ "$status" -eq 0 ]]
	[[ "$(<"$FAKE_CALLS")" == "$BATS_TMP_DIR/other.mkv "* ]]
}

@test "fails when no video is found" {
	rm "$BATS_TMP_DIR/movie.mkv"
	bats_run_zsh "subtitle-sync $BATS_TMP_DIR/movie.srt"
	[[ "$status" -ne 0 ]]
	[[ "$output" == *"No video file found"* ]]
}

@test "fails when --video does not exist" {
	bats_run_zsh "subtitle-sync $BATS_TMP_DIR/movie.srt --video $BATS_TMP_DIR/missing.mkv"
	[[ "$status" -ne 0 ]]
	[[ "$output" == *"Video file not found"* ]]
}

@test "fails on a file that is not an SRT" {
	touch "$BATS_TMP_DIR/movie.txt"
	bats_run_zsh "subtitle-sync $BATS_TMP_DIR/movie.txt"
	[[ "$status" -ne 0 ]]
	[[ "$output" == *"must be an SRT file"* ]]
}

@test "fails on a missing SRT" {
	bats_run_zsh "subtitle-sync $BATS_TMP_DIR/missing.srt"
	[[ "$status" -ne 0 ]]
	[[ "$output" == *"Subtitle file not found"* ]]
}
