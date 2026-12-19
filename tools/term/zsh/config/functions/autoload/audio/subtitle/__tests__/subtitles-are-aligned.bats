bats_load_library 'helper'

# Write an SRT file with 40 cues at irregular gaps, from an offset in seconds
# $1: path, $2: offset
write_srt() {
	local seconds=$2
	local i
	for i in {0..39}; do
		seconds=$((seconds + 3 + (i * 7) % 11))
		printf '%d\n00:%02d:%02d,000 --> 00:%02d:%02d,500\nLine\n\n' \
			"$((i + 1))" \
			"$((seconds / 60))" "$((seconds % 60))" \
			"$((seconds / 60))" "$((seconds % 60))" >>"$1"
	done
}

setup() {
	bats_tmp_dir
	write_srt "$BATS_TMP_DIR/reference.srt" 0
	write_srt "$BATS_TMP_DIR/same.srt" 0
	write_srt "$BATS_TMP_DIR/shifted.srt" 30
}

@test "exits 0 and prints the verdict when aligned" {
	bats_run_zsh "subtitles-are-aligned $BATS_TMP_DIR/same.srt $BATS_TMP_DIR/reference.srt"
	[[ "$status" -eq 0 ]]
	[[ "$(jq --raw-output '.level' <<<"$output")" == "aligned" ]]
	[[ "$(jq --raw-output '.ratio' <<<"$output")" == "1" ]]
}

@test "exits 1 and prints the offset when shifted" {
	bats_run_zsh "subtitles-are-aligned $BATS_TMP_DIR/shifted.srt $BATS_TMP_DIR/reference.srt"
	[[ "$status" -eq 1 ]]
	[[ "$(jq --raw-output '.level' <<<"$output")" == "misaligned" ]]
	[[ "$(jq --raw-output '.offset' <<<"$output")" == "-30" ]]
}

@test "fails on a missing file" {
	bats_run_zsh "subtitles-are-aligned $BATS_TMP_DIR/missing.srt $BATS_TMP_DIR/reference.srt"
	[[ "$status" -ne 0 ]]
	[[ "$output" == *"Cannot find"* ]]
}

@test "fails without two files" {
	bats_run_zsh "subtitles-are-aligned $BATS_TMP_DIR/same.srt"
	[[ "$status" -ne 0 ]]
	[[ "$output" == *"Usage"* ]]
}
