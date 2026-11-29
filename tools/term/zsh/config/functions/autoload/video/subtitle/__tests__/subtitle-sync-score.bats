bats_load_library 'helper'

# Replaces ffs. The fake logs its arguments, fails when FAKE_FAIL is set, writes
# "synced" to the --srtout path and logs a score like ffsubsync does.
setup() {
	bats_tmp_dir
	export FAKE_CALLS="$BATS_TMP_DIR/calls"
	ffs() {
		print -- "$@" >>"$FAKE_CALLS"
		print -u2 -- "INFO - computing alignments..."
		print -u2 -- "INFO - score: 1234.567"
		print -u2 -- "INFO - offset seconds: 1.000"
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

@test "prints the score as a number" {
	bats_run_zsh "subtitle-sync-score $BATS_TMP_DIR/movie.srt"
	[[ "$status" -eq 0 ]]
	[[ "$output" == "1234.567" ]]
}

@test "leaves the SRT untouched" {
	bats_run_zsh "subtitle-sync-score $BATS_TMP_DIR/movie.srt"
	[[ "$(<"$BATS_TMP_DIR/movie.srt")" == $'1\n00:00:01,000 --> 00:00:02,000\nHello' ]]
}

@test "leaves no temporary file next to the SRT" {
	bats_run_zsh "subtitle-sync-score $BATS_TMP_DIR/movie.srt"
	[[ "$(ls "$BATS_TMP_DIR")" == $'calls\nmock.zsh\nmovie.mkv\nmovie.srt' ]]
}

@test "uses the video passed with --video" {
	touch "$BATS_TMP_DIR/other.mkv"
	bats_run_zsh "subtitle-sync-score $BATS_TMP_DIR/movie.srt --video $BATS_TMP_DIR/other.mkv"
	[[ "$status" -eq 0 ]]
	[[ "$(<"$FAKE_CALLS")" == "$BATS_TMP_DIR/other.mkv "* ]]
}

@test "defaults --video to the sibling video with the same base name" {
	bats_run_zsh "subtitle-sync-score $BATS_TMP_DIR/movie.srt"
	[[ "$(<"$FAKE_CALLS")" == "$BATS_TMP_DIR/movie.mkv "* ]]
}

@test "fails when ffs fails" {
	export FAKE_FAIL=1
	bats_run_zsh "subtitle-sync-score $BATS_TMP_DIR/movie.srt"
	[[ "$status" -ne 0 ]]
	[[ "$output" != *"1234.567"* ]]
}

@test "fails when no video is found" {
	rm "$BATS_TMP_DIR/movie.mkv"
	bats_run_zsh "subtitle-sync-score $BATS_TMP_DIR/movie.srt"
	[[ "$status" -ne 0 ]]
	[[ "$output" == *"No video file found"* ]]
}

@test "fails on a file that is not an SRT" {
	touch "$BATS_TMP_DIR/movie.txt"
	bats_run_zsh "subtitle-sync-score $BATS_TMP_DIR/movie.txt"
	[[ "$status" -ne 0 ]]
	[[ "$output" == *"must be an SRT file"* ]]
}
