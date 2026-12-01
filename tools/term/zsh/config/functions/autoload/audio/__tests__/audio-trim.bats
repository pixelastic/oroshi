bats_load_library 'helper'

# Generated once, read-only masters. Each test works on its own copy.
# - padded.mp3: 1s silence, 1s tone, 1s silence, 1s tone, 1s silence (5s)
# - silent.mp3: 3s of silence
setup_file() {
	export MASTER_DIR="$(mktemp --directory)"
	local silence="anullsrc=channel_layout=mono:sample_rate=22050:duration=1"
	local tone="sine=frequency=440:sample_rate=22050:duration=1"
	ffmpeg \
		-loglevel error \
		-f lavfi -i "$silence" \
		-f lavfi -i "$tone" \
		-f lavfi -i "$silence" \
		-f lavfi -i "$tone" \
		-f lavfi -i "$silence" \
		-filter_complex "concat=n=5:v=0:a=1" \
		-codec:a libmp3lame -q:a 2 \
		"$MASTER_DIR/padded.mp3"
	ffmpeg \
		-loglevel error \
		-f lavfi -i "anullsrc=channel_layout=mono:sample_rate=22050:duration=3" \
		-codec:a libmp3lame -q:a 2 \
		"$MASTER_DIR/silent.mp3"
}

teardown_file() {
	rm --recursive --force "$MASTER_DIR"
}

setup() {
	bats_tmp_dir
	cp "$MASTER_DIR"/*.mp3 "$BATS_TMP_DIR/"
}

# Duration in seconds, as a float
duration_of() {
	ffprobe \
		-v error \
		-show_entries format=duration \
		-of default=noprint_wrappers=1:nokey=1 \
		"$1"
}

# Succeeds when $1 < $2 (floats)
is_less_than() {
	[[ "$(echo "$1 < $2" | bc)" == "1" ]]
}

@test "keeps the silence in the middle of the file" {
	bats_run_zsh "audio-trim $BATS_TMP_DIR/padded.mp3 $BATS_TMP_DIR/out.mp3"
	[[ "$status" -eq 0 ]]
	# Tone + silence + tone = 3s, plus margins and frame precision
	is_less_than 2.9 "$(duration_of "$BATS_TMP_DIR/out.mp3")"
}

@test "removes the leading and trailing silence" {
	bats_run_zsh "audio-trim $BATS_TMP_DIR/padded.mp3 $BATS_TMP_DIR/out.mp3"
	is_less_than "$(duration_of "$BATS_TMP_DIR/out.mp3")" 3.4
}

@test "writes to the second path and keeps the original" {
	local before="$(duration_of "$BATS_TMP_DIR/padded.mp3")"
	bats_run_zsh "audio-trim $BATS_TMP_DIR/padded.mp3 $BATS_TMP_DIR/out.mp3"
	[[ "$(duration_of "$BATS_TMP_DIR/padded.mp3")" == "$before" ]]
}

@test "overwrites the original when given one argument" {
	bats_run_zsh "audio-trim $BATS_TMP_DIR/padded.mp3"
	[[ "$status" -eq 0 ]]
	is_less_than "$(duration_of "$BATS_TMP_DIR/padded.mp3")" 3.4
}

@test "keeps the original and fails when the whole file is silent" {
	local before="$(duration_of "$BATS_TMP_DIR/silent.mp3")"
	bats_run_zsh "audio-trim $BATS_TMP_DIR/silent.mp3"
	[[ "$status" -eq 1 ]]
	[[ "$output" == *"✘"* ]]
	[[ "$(duration_of "$BATS_TMP_DIR/silent.mp3")" == "$before" ]]
}

@test "does not create the output when the whole file is silent" {
	bats_run_zsh "audio-trim $BATS_TMP_DIR/silent.mp3 $BATS_TMP_DIR/out.mp3"
	[[ "$status" -eq 1 ]]
	[[ ! -e "$BATS_TMP_DIR/out.mp3" ]]
}

@test "fails when the file does not exist" {
	bats_run_zsh "audio-trim $BATS_TMP_DIR/missing.mp3"
	[[ "$status" -eq 1 ]]
}
