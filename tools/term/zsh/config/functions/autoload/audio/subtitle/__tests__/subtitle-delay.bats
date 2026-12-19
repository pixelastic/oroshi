bats_load_library 'helper'

setup() {
	bats_tmp_dir
	printf '1\n00:00:01,000 --> 00:00:02,000\nHello\n' >"$BATS_TMP_DIR/a.srt"
}

@test "shifts the cues with a positive delay" {
	bats_run_zsh "subtitle-delay $BATS_TMP_DIR/a.srt --delay 1.5"
	[[ "$status" -eq 0 ]]
	[[ "$(<"$BATS_TMP_DIR/a.srt")" == $'1\n00:00:02,500 --> 00:00:03,500\nHello' ]]
}

@test "shifts the cues with a negative delay" {
	bats_run_zsh "subtitle-delay $BATS_TMP_DIR/a.srt --delay -0.5"
	[[ "$status" -eq 0 ]]
	[[ "$(<"$BATS_TMP_DIR/a.srt")" == $'1\n00:00:00,500 --> 00:00:01,500\nHello' ]]
}

@test "fails on a missing file" {
	bats_run_zsh "subtitle-delay $BATS_TMP_DIR/missing.srt --delay 1"
	[[ "$status" -ne 0 ]]
	[[ "$output" == *"Cannot find"* ]]
}

@test "fails without a delay" {
	bats_run_zsh "subtitle-delay $BATS_TMP_DIR/a.srt"
	[[ "$status" -ne 0 ]]
	[[ "$output" == *"--delay is required"* ]]
}
