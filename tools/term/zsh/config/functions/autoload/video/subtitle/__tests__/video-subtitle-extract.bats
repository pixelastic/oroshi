bats_load_library 'helper'

setup() {
	bats_tmp_dir
	touch "$BATS_TMP_DIR/a.mkv" "$BATS_TMP_DIR/b.mkv" "$BATS_TMP_DIR/c.mp4"

	# Tracks of every video: first one is an image track, then French, then English
	cat >"$BATS_TMP_DIR/tracks.json" <<'JSON'
[
  {"index":0,"language":"eng","title":"Image","codec":"hdmv_pgs_subtitle"},
  {"index":1,"language":"fra","title":"Français","codec":"subrip"},
  {"index":2,"language":"eng","title":"English","codec":"ass"}
]
JSON
	# video-subtitle-list answers the tracks file
	video-subtitle-list() { cat "$BATS_TMP_DIR/tracks.json"; }
	# ffmpeg logs its arguments, and creates the output file (its last argument)
	ffmpeg() {
		echo "$*" >>"$BATS_TMP_DIR/ffmpeg-calls"
		echo "subtitle" >"${@[-1]}"
	}
	bats_mock video-subtitle-list ffmpeg
}

# Track choice

@test "extracts the first text track without a flag" {
	bats_run_zsh "video-subtitle-extract $BATS_TMP_DIR/a.mkv"
	[[ "$status" -eq 0 ]]
	[[ "$(<"$BATS_TMP_DIR/a.srt")" == "subtitle" ]]
	local calls="$(<"$BATS_TMP_DIR/ffmpeg-calls")"
	[[ "$calls" == *"-map 0:s:1"* ]]
	[[ "$calls" == *"-c:s srt"* ]]
}

@test "extracts the French track with --french, whichever alias it uses" {
	bats_run_zsh "video-subtitle-extract --french $BATS_TMP_DIR/a.mkv"
	[[ "$status" -eq 0 ]]
	[[ "$(<"$BATS_TMP_DIR/ffmpeg-calls")" == *"-map 0:s:1"* ]]
}

@test "extracts the English track with --english, skipping image tracks" {
	bats_run_zsh "video-subtitle-extract --english $BATS_TMP_DIR/a.mkv"
	[[ "$status" -eq 0 ]]
	[[ "$(<"$BATS_TMP_DIR/ffmpeg-calls")" == *"-map 0:s:2"* ]]
}

@test "prints the chosen track on stderr" {
	bats_run_zsh "video-subtitle-extract --english $BATS_TMP_DIR/a.mkv"
	[[ "$status" -eq 0 ]]
	[[ "$output" == *"eng"* ]]
	[[ "$output" == *"English"* ]]
}

@test "fails and leaves no file when the language has no track" {
	echo '[{"index":0,"language":"eng","title":"English","codec":"subrip"}]' >"$BATS_TMP_DIR/tracks.json"
	bats_run_zsh "video-subtitle-extract --french $BATS_TMP_DIR/a.mkv"
	[[ "$status" -eq 2 ]]
	[[ "$output" == *"No"* ]]
	[[ ! -e "$BATS_TMP_DIR/a.srt" ]]
	[[ ! -e "$BATS_TMP_DIR/ffmpeg-calls" ]]
}

@test "fails when every track is image-based" {
	echo '[{"index":0,"language":"eng","title":"","codec":"dvd_subtitle"}]' >"$BATS_TMP_DIR/tracks.json"
	bats_run_zsh "video-subtitle-extract $BATS_TMP_DIR/a.mkv"
	[[ "$status" -ne 0 ]]
	[[ ! -e "$BATS_TMP_DIR/a.srt" ]]
}

# Batch

@test "extracts several files in order" {
	bats_run_zsh "video-subtitle-extract $BATS_TMP_DIR/b.mkv $BATS_TMP_DIR/a.mkv"
	[[ "$status" -eq 0 ]]
	[[ -s "$BATS_TMP_DIR/a.srt" ]]
	[[ -s "$BATS_TMP_DIR/b.srt" ]]
	[[ "$(sed --quiet '1p' "$BATS_TMP_DIR/ffmpeg-calls")" == *"b.mkv"* ]]
	[[ "$(sed --quiet '2p' "$BATS_TMP_DIR/ffmpeg-calls")" == *"a.mkv"* ]]
}

@test "fails on an existing output without --force" {
	echo "old" >"$BATS_TMP_DIR/a.srt"
	bats_run_zsh "video-subtitle-extract $BATS_TMP_DIR/a.mkv"
	[[ "$status" -ne 0 ]]
	[[ "$output" == *"already exists"* ]]
	[[ "$(<"$BATS_TMP_DIR/a.srt")" == "old" ]]
}

@test "overwrites an existing output with --force and -f" {
	echo "old" >"$BATS_TMP_DIR/a.srt"
	bats_run_zsh "video-subtitle-extract --force $BATS_TMP_DIR/a.mkv"
	[[ "$status" -eq 0 ]]
	[[ "$(<"$BATS_TMP_DIR/a.srt")" == "subtitle" ]]

	echo "old" >"$BATS_TMP_DIR/a.srt"
	bats_run_zsh "video-subtitle-extract -f $BATS_TMP_DIR/a.mkv"
	[[ "$status" -eq 0 ]]
	[[ "$(<"$BATS_TMP_DIR/a.srt")" == "subtitle" ]]
}

@test "converts nothing when a later input already has an output" {
	echo "old" >"$BATS_TMP_DIR/b.srt"
	bats_run_zsh "video-subtitle-extract $BATS_TMP_DIR/a.mkv $BATS_TMP_DIR/b.mkv"
	[[ "$status" -ne 0 ]]
	[[ ! -e "$BATS_TMP_DIR/a.srt" ]]
	[[ ! -e "$BATS_TMP_DIR/ffmpeg-calls" ]]
}

@test "fails with status 1 when the track list cannot be read" {
	video-subtitle-list() { return 1; }
	bats_mock video-subtitle-list
	bats_run_zsh "video-subtitle-extract $BATS_TMP_DIR/a.mkv"
	[[ "$status" -eq 1 ]]
	[[ ! -e "$BATS_TMP_DIR/ffmpeg-calls" ]]
}

@test "converts nothing when a later input has no fitting track" {
	video-subtitle-list() {
		if [[ "$1" == *b.mkv ]]; then
			echo '[]'
			return 0
		fi
		cat "$BATS_TMP_DIR/tracks.json"
	}
	bats_mock video-subtitle-list
	bats_run_zsh "video-subtitle-extract $BATS_TMP_DIR/a.mkv $BATS_TMP_DIR/b.mkv"
	[[ "$status" -ne 0 ]]
	[[ ! -e "$BATS_TMP_DIR/a.srt" ]]
	[[ ! -e "$BATS_TMP_DIR/ffmpeg-calls" ]]
}

@test "removes the temp file and stops the batch when ffmpeg fails" {
	ffmpeg() {
		echo "$*" >>"$BATS_TMP_DIR/ffmpeg-calls"
		echo "partial" >"${@[-1]}"
		return 1
	}
	bats_mock ffmpeg
	bats_run_zsh "video-subtitle-extract $BATS_TMP_DIR/a.mkv $BATS_TMP_DIR/b.mkv"
	[[ "$status" -ne 0 ]]
	[[ ! -e "$BATS_TMP_DIR/a.srt" ]]
	[[ ! -e "$BATS_TMP_DIR/b.srt" ]]
	[[ -z "$(find "$BATS_TMP_DIR" -name '*.tmp-*')" ]]
	[[ "$(wc --lines <"$BATS_TMP_DIR/ffmpeg-calls")" -eq 1 ]]
}

# Validation

@test "rejects a non-mkv input" {
	bats_run_zsh "video-subtitle-extract $BATS_TMP_DIR/c.mp4"
	[[ "$status" -ne 0 ]]
	[[ "$output" == *"not supported"* ]]
}

@test "fails on a missing input" {
	bats_run_zsh "video-subtitle-extract $BATS_TMP_DIR/missing.mkv"
	[[ "$status" -ne 0 ]]
	[[ "$output" == *"does not exist"* ]]
}

@test "fails without input" {
	bats_run_zsh "video-subtitle-extract"
	[[ "$status" -ne 0 ]]
	[[ "$output" == *"No input"* ]]
}

@test "fails when --english and --french are combined" {
	bats_run_zsh "video-subtitle-extract --english --french $BATS_TMP_DIR/a.mkv"
	[[ "$status" -ne 0 ]]
	[[ "$output" == *"cannot be combined"* ]]
}

@test "writes the srt at the --output path" {
	bats_run_zsh "video-subtitle-extract --output $BATS_TMP_DIR/other.srt $BATS_TMP_DIR/a.mkv"
	[[ "$status" -eq 0 ]]
	[[ -s "$BATS_TMP_DIR/other.srt" ]]
	[[ ! -e "$BATS_TMP_DIR/a.srt" ]]
}

@test "keeps an existing --output file without --force" {
	echo "old" >"$BATS_TMP_DIR/other.srt"
	bats_run_zsh "video-subtitle-extract --output $BATS_TMP_DIR/other.srt $BATS_TMP_DIR/a.mkv"
	[[ "$status" -eq 1 ]]
	[[ "$(<"$BATS_TMP_DIR/other.srt")" == "old" ]]
}

@test "refuses --output with several inputs" {
	bats_run_zsh "video-subtitle-extract --output $BATS_TMP_DIR/other.srt $BATS_TMP_DIR/a.mkv $BATS_TMP_DIR/b.mkv"
	[[ "$status" -eq 1 ]]
	[[ "$output" == *"--output only works with one input"* ]]
	[[ ! -e "$BATS_TMP_DIR/other.srt" ]]
}
