bats_load_library 'helper'

# Replaces subtitle-sync-score. The fake logs its arguments and prints the score
# from FAKE_SCORE, or fails when FAKE_FAIL is set.
setup() {
	bats_tmp_dir
	export FAKE_CALLS="$BATS_TMP_DIR/calls"
	export FAKE_SCORE="1234.567"
	subtitle-sync-score() {
		print -- "$@" >>"$FAKE_CALLS"
		if [[ -n "$FAKE_FAIL" ]]; then
			return 1
		fi
		print -- "$FAKE_SCORE"
	}
	bats_mock subtitle-sync-score
	printf '1\n00:00:01,000 --> 00:00:02,000\nHello\n' >"$BATS_TMP_DIR/movie.srt"
	touch "$BATS_TMP_DIR/movie.mkv"
}

@test "exits 0 when the score is above the threshold" {
	export FAKE_SCORE="1234.567"
	bats_run_zsh "subtitle-is-synced $BATS_TMP_DIR/movie.srt"
	[[ "$status" -eq 0 ]]
}

@test "exits 1 when the score is below the threshold" {
	export FAKE_SCORE="-12.5"
	bats_run_zsh "subtitle-is-synced $BATS_TMP_DIR/movie.srt"
	[[ "$status" -eq 1 ]]
}

@test "exits 1 when the score equals the threshold" {
	export FAKE_SCORE="0"
	bats_run_zsh "subtitle-is-synced $BATS_TMP_DIR/movie.srt"
	[[ "$status" -eq 1 ]]
}

@test "exits 0 on a small positive score" {
	export FAKE_SCORE="0.5"
	bats_run_zsh "subtitle-is-synced $BATS_TMP_DIR/movie.srt"
	[[ "$status" -eq 0 ]]
}

@test "defaults --video to the sibling video with the same base name" {
	bats_run_zsh "subtitle-is-synced $BATS_TMP_DIR/movie.srt"
	[[ "$(<"$FAKE_CALLS")" == *"--video $BATS_TMP_DIR/movie.mkv"* ]]
}

@test "uses the video passed with --video" {
	touch "$BATS_TMP_DIR/other.mkv"
	bats_run_zsh "subtitle-is-synced $BATS_TMP_DIR/movie.srt --video $BATS_TMP_DIR/other.mkv"
	[[ "$status" -eq 0 ]]
	[[ "$(<"$FAKE_CALLS")" == *"--video $BATS_TMP_DIR/other.mkv"* ]]
}

@test "fails with a clear error when no video is found" {
	rm "$BATS_TMP_DIR/movie.mkv"
	bats_run_zsh "subtitle-is-synced $BATS_TMP_DIR/movie.srt"
	[[ "$status" -ne 0 ]]
	[[ "$output" == *"No video file found"* ]]
}

@test "fails with a clear error when the --video file is missing" {
	bats_run_zsh "subtitle-is-synced $BATS_TMP_DIR/movie.srt --video $BATS_TMP_DIR/nope.mkv"
	[[ "$status" -ne 0 ]]
	[[ "$output" == *"Video file not found"* ]]
}

@test "fails when the score cannot be computed" {
	export FAKE_FAIL=1
	bats_run_zsh "subtitle-is-synced $BATS_TMP_DIR/movie.srt"
	[[ "$status" -ne 0 ]]
}
