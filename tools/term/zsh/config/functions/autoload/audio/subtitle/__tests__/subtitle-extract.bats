bats_load_library 'helper'

setup() {
	bats_disable_worktree_aware
	bats_tmp_dir
	touch "$BATS_TMP_DIR/a.mp3" "$BATS_TMP_DIR/b.wav" "$BATS_TMP_DIR/c.mp3" "$BATS_TMP_DIR/d.ogg" "$BATS_TMP_DIR/e.mp4" "$BATS_TMP_DIR/f.mkv"

	# secret-read returns a fake key
	secret-read() { echo "fake-key"; }
	# audio-duration answers one minute
	audio-duration() { echo "60.000000"; }
	# ffmpeg logs its arguments, and creates the output file (its last argument)
	ffmpeg() {
		echo "$*" >>"$BATS_TMP_DIR/ffmpeg-calls"
		touch "${@[-1]}"
	}
	# curl logs its arguments, and answers with one segment
	curl() {
		printf '%s\n' "$@" >>"$BATS_TMP_DIR/curl-calls"
		echo '{"segments":[{"start":0,"end":1.5,"text":" Hello"}]}'
	}
	bats_mock secret-read audio-duration ffmpeg curl
}

# Output

@test "writes the srt next to the source for mp3 and wav" {
	bats_run_zsh "subtitle-extract $BATS_TMP_DIR/a.mp3 $BATS_TMP_DIR/b.wav"
	[[ "$status" -eq 0 ]]
	[[ "$(<"$BATS_TMP_DIR/a.srt")" == $'1\n00:00:00,000 --> 00:00:01,500\nHello' ]]
	[[ -s "$BATS_TMP_DIR/b.srt" ]]
}

@test "transcribes an mp4 input" {
	bats_run_zsh "subtitle-extract $BATS_TMP_DIR/e.mp4"
	[[ "$status" -eq 0 ]]
	[[ "$(<"$BATS_TMP_DIR/e.srt")" == $'1\n00:00:00,000 --> 00:00:01,500\nHello' ]]
	# The video stream is dropped
	[[ "$(<"$BATS_TMP_DIR/ffmpeg-calls")" == *"-vn"* ]]
}

@test "converts inputs in order" {
	bats_run_zsh "subtitle-extract $BATS_TMP_DIR/b.wav $BATS_TMP_DIR/a.mp3"
	[[ "$status" -eq 0 ]]
	[[ "$(sed --quiet '1p' "$BATS_TMP_DIR/ffmpeg-calls")" == *"b.wav"* ]]
	[[ "$(sed --quiet '2p' "$BATS_TMP_DIR/ffmpeg-calls")" == *"a.mp3"* ]]
}

@test "dispatches on the lowercased extension" {
	touch "$BATS_TMP_DIR/LOUD.MP3"
	bats_run_zsh "subtitle-extract $BATS_TMP_DIR/LOUD.MP3"
	[[ "$status" -eq 0 ]]
	[[ -s "$BATS_TMP_DIR/LOUD.srt" ]]
}

# Upload

@test "uploads a mono audio file" {
	bats_run_zsh "subtitle-extract $BATS_TMP_DIR/a.mp3"
	[[ "$status" -eq 0 ]]
	[[ "$(<"$BATS_TMP_DIR/ffmpeg-calls")" == *"-ac 1"* ]]
}

@test "sends the key as bearer token and the model before the file" {
	bats_run_zsh "subtitle-extract $BATS_TMP_DIR/a.mp3"
	[[ "$status" -eq 0 ]]
	local calls="$(<"$BATS_TMP_DIR/curl-calls")"
	[[ "$calls" == *"Authorization: Bearer fake-key"* ]]
	[[ "$calls" == *"https://api.together.ai/v1/audio/transcriptions"* ]]
	local modelLine="$(grep --line-number 'model=openai/whisper-large-v3' "$BATS_TMP_DIR/curl-calls" | cut --delimiter=: --fields=1)"
	local fileLine="$(grep --line-number 'file=@' "$BATS_TMP_DIR/curl-calls" | cut --delimiter=: --fields=1)"
	[[ -n "$modelLine" ]]
	[[ -n "$fileLine" ]]
	[[ "$modelLine" -lt "$fileLine" ]]
}

@test "sends language auto and verbose_json" {
	bats_run_zsh "subtitle-extract $BATS_TMP_DIR/a.mp3"
	[[ "$status" -eq 0 ]]
	local calls="$(<"$BATS_TMP_DIR/curl-calls")"
	[[ "$calls" == *"language=auto"* ]]
	[[ "$calls" == *"response_format=verbose_json"* ]]
	[[ "$calls" == *"timestamp_granularities=segment"* ]]
}

@test "sends language en with --english" {
	bats_run_zsh "subtitle-extract --english $BATS_TMP_DIR/a.mp3"
	[[ "$status" -eq 0 ]]
	local calls="$(<"$BATS_TMP_DIR/curl-calls")"
	[[ "$calls" == *"language=en"* ]]
	[[ "$calls" != *"language=auto"* ]]
}

@test "sends language fr with --french" {
	bats_run_zsh "subtitle-extract --french $BATS_TMP_DIR/a.mp3"
	[[ "$status" -eq 0 ]]
	local calls="$(<"$BATS_TMP_DIR/curl-calls")"
	[[ "$calls" == *"language=fr"* ]]
	[[ "$calls" != *"language=auto"* ]]
}

@test "errors when both language flags are given" {
	bats_run_zsh "subtitle-extract --english --french $BATS_TMP_DIR/a.mp3"
	[[ "$status" -eq 1 ]]
	[[ "$output" == *"--english"* ]]
	[[ "$output" == *"--french"* ]]
	[[ ! -e "$BATS_TMP_DIR/a.srt" ]]
	[[ ! -e "$BATS_TMP_DIR/curl-calls" ]]
}

# Duration limit

@test "errors on audio over four hours, without calling the API" {
	audio-duration() { echo "14400.500000"; }
	bats_mock audio-duration
	bats_run_zsh "subtitle-extract $BATS_TMP_DIR/a.mp3"
	[[ "$status" -eq 1 ]]
	[[ "$output" == *"a.mp3"* ]]
	[[ "$output" == *"four hours"* ]]
	[[ "$output" == *"Together"* ]]
	[[ ! -e "$BATS_TMP_DIR/a.srt" ]]
	[[ ! -e "$BATS_TMP_DIR/curl-calls" ]]
}

@test "accepts audio of exactly four hours" {
	audio-duration() { echo "14400.000000"; }
	bats_mock audio-duration
	bats_run_zsh "subtitle-extract $BATS_TMP_DIR/a.mp3"
	[[ "$status" -eq 0 ]]
	[[ -s "$BATS_TMP_DIR/a.srt" ]]
}

# Existing output

@test "fails on an existing srt, and leaves it untouched" {
	echo "old" >"$BATS_TMP_DIR/a.srt"
	bats_run_zsh "subtitle-extract $BATS_TMP_DIR/a.mp3"
	[[ "$status" -eq 1 ]]
	[[ "$output" == *"already exists"* ]]
	[[ "$output" == *"--force"* ]]
	[[ "$(<"$BATS_TMP_DIR/a.srt")" == "old" ]]
	[[ ! -e "$BATS_TMP_DIR/curl-calls" ]]
}

@test "overwrites an existing srt with --force" {
	echo "old" >"$BATS_TMP_DIR/a.srt"
	bats_run_zsh "subtitle-extract --force $BATS_TMP_DIR/a.mp3"
	[[ "$status" -eq 0 ]]
	[[ "$(<"$BATS_TMP_DIR/a.srt")" == *"Hello"* ]]
}

@test "overwrites an existing srt with -f" {
	echo "old" >"$BATS_TMP_DIR/a.srt"
	bats_run_zsh "subtitle-extract -f $BATS_TMP_DIR/a.mp3"
	[[ "$status" -eq 0 ]]
	[[ "$(<"$BATS_TMP_DIR/a.srt")" == *"Hello"* ]]
}

# Failures

@test "leaves no partial output when the API fails" {
	curl() { return 22; }
	bats_mock curl
	bats_run_zsh "subtitle-extract $BATS_TMP_DIR/a.mp3"
	[[ "$status" -eq 1 ]]
	[[ "$output" == *"a.mp3"* ]]
	# No srt, and no hidden temp file
	[[ "$(find "$BATS_TMP_DIR" -name '*.srt' -o -name '*.tmp*' | wc --lines)" -eq 0 ]]
}

@test "leaves no partial output when ffmpeg fails" {
	ffmpeg() { return 1; }
	bats_mock ffmpeg
	bats_run_zsh "subtitle-extract $BATS_TMP_DIR/a.mp3"
	[[ "$status" -eq 1 ]]
	[[ "$(find "$BATS_TMP_DIR" -name '*.srt' -o -name '*.tmp*' | wc --lines)" -eq 0 ]]
}

@test "stops the batch at the first failure" {
	# curl answers once, then fails
	curl() {
		echo x >>"$BATS_TMP_DIR/curl-calls"
		if [[ "$(wc --lines <"$BATS_TMP_DIR/curl-calls")" -gt 1 ]]; then
			return 22
		fi
		echo '{"segments":[{"start":0,"end":1.5,"text":"Hello"}]}'
	}
	bats_mock curl
	bats_run_zsh "subtitle-extract $BATS_TMP_DIR/a.mp3 $BATS_TMP_DIR/b.wav $BATS_TMP_DIR/c.mp3"
	[[ "$status" -eq 1 ]]
	[[ -s "$BATS_TMP_DIR/a.srt" ]]
	[[ ! -e "$BATS_TMP_DIR/b.srt" ]]
	[[ ! -e "$BATS_TMP_DIR/c.srt" ]]
	[[ "$(wc --lines <"$BATS_TMP_DIR/curl-calls")" -eq 2 ]]
}

@test "fails when the API answers without segments" {
	curl() { echo '{"error":"nope"}'; }
	bats_mock curl
	bats_run_zsh "subtitle-extract $BATS_TMP_DIR/a.mp3"
	[[ "$status" -eq 1 ]]
	[[ ! -e "$BATS_TMP_DIR/a.srt" ]]
}

@test "fails with a clear message when the secret is missing" {
	secret-read() { return 1; }
	bats_mock secret-read
	bats_run_zsh "subtitle-extract $BATS_TMP_DIR/a.mp3"
	[[ "$status" -eq 1 ]]
	[[ "$output" == *"TOGETHER_AI_API_KEY_STT"* ]]
	[[ ! -e "$BATS_TMP_DIR/a.srt" ]]
	[[ ! -e "$BATS_TMP_DIR/curl-calls" ]]
}

# Validation

@test "rejects an unsupported extension, and lists the supported ones" {
	bats_run_zsh "subtitle-extract $BATS_TMP_DIR/d.ogg"
	[[ "$status" -eq 1 ]]
	[[ "$output" == *"d.ogg"* ]]
	[[ "$output" == *"mp3"* ]]
	[[ "$output" == *"wav"* ]]
}

@test "rejects a missing file" {
	bats_run_zsh "subtitle-extract $BATS_TMP_DIR/missing.mp3"
	[[ "$status" -eq 1 ]]
	[[ "$output" == *"missing.mp3"* ]]
}

@test "rejects no input" {
	bats_run_zsh "subtitle-extract"
	[[ "$status" -eq 1 ]]
	[[ "$output" == *"No input"* ]]
}

@test "validates every input before the first conversion" {
	bats_run_zsh "subtitle-extract $BATS_TMP_DIR/a.mp3 $BATS_TMP_DIR/d.ogg"
	[[ "$status" -eq 1 ]]
	[[ ! -e "$BATS_TMP_DIR/a.srt" ]]
	[[ ! -e "$BATS_TMP_DIR/ffmpeg-calls" ]]
}

# Embedded mkv track

mkv_tracks() {
	echo "$1" >"$BATS_TMP_DIR/tracks.json"
	video-subtitle-list() { cat "$BATS_TMP_DIR/tracks.json"; }
	bats_mock video-subtitle-list
}

@test "extracts the English track of an mkv by default" {
	mkv_tracks '[{"index":0,"language":"fre","title":"Français","codec":"subrip"},{"index":1,"language":"eng","title":"English","codec":"subrip"}]'
	bats_run_zsh "subtitle-extract $BATS_TMP_DIR/f.mkv"
	[[ "$status" -eq 0 ]]
	[[ -e "$BATS_TMP_DIR/f.srt" ]]
	[[ "$(<"$BATS_TMP_DIR/ffmpeg-calls")" == *"-map 0:s:1"* ]]
}

@test "extracts the French track of an mkv when there is no English one" {
	mkv_tracks '[{"index":0,"language":"spa","title":"","codec":"subrip"},{"index":1,"language":"fre","title":"Français","codec":"subrip"}]'
	bats_run_zsh "subtitle-extract $BATS_TMP_DIR/f.mkv"
	[[ "$status" -eq 0 ]]
	[[ "$(<"$BATS_TMP_DIR/ffmpeg-calls")" == *"-map 0:s:1"* ]]
}

@test "extracts the first track of an mkv otherwise" {
	mkv_tracks '[{"index":0,"language":"spa","title":"","codec":"subrip"},{"index":1,"language":"ger","title":"","codec":"subrip"}]'
	bats_run_zsh "subtitle-extract $BATS_TMP_DIR/f.mkv"
	[[ "$status" -eq 0 ]]
	[[ "$(<"$BATS_TMP_DIR/ffmpeg-calls")" == *"-map 0:s:0"* ]]
}

@test "extracts the French track of an mkv with --french" {
	mkv_tracks '[{"index":0,"language":"eng","title":"English","codec":"subrip"},{"index":1,"language":"fre","title":"Français","codec":"subrip"}]'
	bats_run_zsh "subtitle-extract --french $BATS_TMP_DIR/f.mkv"
	[[ "$status" -eq 0 ]]
	[[ "$(<"$BATS_TMP_DIR/ffmpeg-calls")" == *"-map 0:s:1"* ]]
}

@test "extracts the English track of an mkv with --english" {
	mkv_tracks '[{"index":0,"language":"fre","title":"Français","codec":"subrip"},{"index":1,"language":"eng","title":"English","codec":"subrip"}]'
	bats_run_zsh "subtitle-extract --english $BATS_TMP_DIR/f.mkv"
	[[ "$status" -eq 0 ]]
	[[ "$(<"$BATS_TMP_DIR/ffmpeg-calls")" == *"-map 0:s:1"* ]]
}

@test "prints a notice with the language and title of the chosen track" {
	mkv_tracks '[{"index":0,"language":"fre","title":"Français forcé","codec":"subrip"}]'
	bats_run_zsh "subtitle-extract $BATS_TMP_DIR/f.mkv"
	[[ "$status" -eq 0 ]]
	[[ "$output" == *"fre"* ]]
	[[ "$output" == *"Français forcé"* ]]
}

@test "makes no API call when an mkv track is used" {
	mkv_tracks '[{"index":0,"language":"eng","title":"English","codec":"subrip"}]'
	bats_run_zsh "subtitle-extract $BATS_TMP_DIR/f.mkv"
	[[ "$status" -eq 0 ]]
	[[ ! -e "$BATS_TMP_DIR/curl-calls" ]]
}

@test "transcribes an mkv without subtitle tracks, with a notice" {
	mkv_tracks '[]'
	bats_run_zsh "subtitle-extract $BATS_TMP_DIR/f.mkv"
	[[ "$status" -eq 0 ]]
	[[ "$output" == *"no subtitle track"* ]]
	[[ "$output" == *"transcri"* ]]
	[[ "$(<"$BATS_TMP_DIR/f.srt")" == $'1\n00:00:00,000 --> 00:00:01,500\nHello' ]]
	[[ "$(<"$BATS_TMP_DIR/ffmpeg-calls")" == *"-vn"* ]]
}

@test "transcribes with language=fr when --french finds no French track" {
	mkv_tracks '[{"index":0,"language":"eng","title":"English","codec":"subrip"}]'
	bats_run_zsh "subtitle-extract --french $BATS_TMP_DIR/f.mkv"
	[[ "$status" -eq 0 ]]
	[[ "$(<"$BATS_TMP_DIR/curl-calls")" == *"language=fr"* ]]
}

@test "transcribes with language=auto when there is no flag and no track" {
	mkv_tracks '[]'
	bats_run_zsh "subtitle-extract $BATS_TMP_DIR/f.mkv"
	[[ "$status" -eq 0 ]]
	[[ "$(<"$BATS_TMP_DIR/curl-calls")" == *"language=auto"* ]]
}

@test "sends the fallback notice to stderr" {
	mkv_tracks '[]'
	bats_run_zsh "subtitle-extract $BATS_TMP_DIR/f.mkv 2>&1 >/dev/null"
	[[ "$status" -eq 0 ]]
	[[ "$output" == *"no subtitle track"* ]]
}

@test "refuses an mkv over four hours when falling back to transcription" {
	mkv_tracks '[]'
	audio-duration() { echo "14401"; }
	bats_mock audio-duration
	bats_run_zsh "subtitle-extract $BATS_TMP_DIR/f.mkv"
	[[ "$status" -eq 1 ]]
	[[ "$output" == *"four hours"* ]]
	[[ ! -e "$BATS_TMP_DIR/curl-calls" ]]
}

@test "skips an existing mkv srt, and overwrites it with --force" {
	mkv_tracks '[{"index":0,"language":"eng","title":"English","codec":"subrip"}]'
	echo "old" >"$BATS_TMP_DIR/f.srt"
	bats_run_zsh "subtitle-extract $BATS_TMP_DIR/f.mkv"
	[[ "$status" -eq 1 ]]
	[[ "$output" == *"already exists"* ]]
	[[ "$(<"$BATS_TMP_DIR/f.srt")" == "old" ]]
	bats_run_zsh "subtitle-extract --force $BATS_TMP_DIR/f.mkv"
	[[ "$status" -eq 0 ]]
	[[ "$(<"$BATS_TMP_DIR/f.srt")" != "old" ]]
}

@test "leaves no partial output when ffmpeg fails on an mkv" {
	mkv_tracks '[{"index":0,"language":"eng","title":"English","codec":"subrip"}]'
	ffmpeg() { return 1; }
	bats_mock ffmpeg
	bats_run_zsh "subtitle-extract $BATS_TMP_DIR/f.mkv"
	[[ "$status" -eq 1 ]]
	[[ "$(find "$BATS_TMP_DIR" -name '*.srt' -o -name '*.tmp*' | wc --lines)" -eq 0 ]]
}

@test "extracts an mkv track when the environment forces colors" {
	mkv_tracks '[{"index":0,"language":"fre","title":"Français","codec":"subrip"},{"index":1,"language":"eng","title":"English","codec":"subrip"}]'
	bats_run_zsh "FORCE_COLOR=1 subtitle-extract $BATS_TMP_DIR/f.mkv"
	[[ "$status" -eq 0 ]]
	[[ "$(<"$BATS_TMP_DIR/ffmpeg-calls")" == *"-map 0:s:1 "* ]]
}
