bats_load_library 'helper'

setup() {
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
	bats_run_zsh "subtitle-generate $BATS_TMP_DIR/a.mp3 $BATS_TMP_DIR/b.wav"
	[[ "$status" -eq 0 ]]
	[[ "$(<"$BATS_TMP_DIR/a.srt")" == $'1\n00:00:00,000 --> 00:00:01,500\nHello' ]]
	[[ -s "$BATS_TMP_DIR/b.srt" ]]
}

@test "transcribes an mp4 input" {
	bats_run_zsh "subtitle-generate $BATS_TMP_DIR/e.mp4"
	[[ "$status" -eq 0 ]]
	[[ "$(<"$BATS_TMP_DIR/e.srt")" == $'1\n00:00:00,000 --> 00:00:01,500\nHello' ]]
	# The video stream is dropped
	[[ "$(<"$BATS_TMP_DIR/ffmpeg-calls")" == *"-vn"* ]]
}

@test "converts inputs in order" {
	bats_run_zsh "subtitle-generate $BATS_TMP_DIR/b.wav $BATS_TMP_DIR/a.mp3"
	[[ "$status" -eq 0 ]]
	[[ "$(sed --quiet '1p' "$BATS_TMP_DIR/ffmpeg-calls")" == *"b.wav"* ]]
	[[ "$(sed --quiet '2p' "$BATS_TMP_DIR/ffmpeg-calls")" == *"a.mp3"* ]]
}

@test "dispatches on the lowercased extension" {
	touch "$BATS_TMP_DIR/LOUD.MP3"
	bats_run_zsh "subtitle-generate $BATS_TMP_DIR/LOUD.MP3"
	[[ "$status" -eq 0 ]]
	[[ -s "$BATS_TMP_DIR/LOUD.srt" ]]
}

# Upload

@test "uploads a mono audio file" {
	bats_run_zsh "subtitle-generate $BATS_TMP_DIR/a.mp3"
	[[ "$status" -eq 0 ]]
	[[ "$(<"$BATS_TMP_DIR/ffmpeg-calls")" == *"-ac 1"* ]]
}

@test "sends the key as bearer token and the model before the file" {
	bats_run_zsh "subtitle-generate $BATS_TMP_DIR/a.mp3"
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
	bats_run_zsh "subtitle-generate $BATS_TMP_DIR/a.mp3"
	[[ "$status" -eq 0 ]]
	local calls="$(<"$BATS_TMP_DIR/curl-calls")"
	[[ "$calls" == *"language=auto"* ]]
	[[ "$calls" == *"response_format=verbose_json"* ]]
	[[ "$calls" == *"timestamp_granularities=segment"* ]]
}

@test "sends language en with --english" {
	bats_run_zsh "subtitle-generate --english $BATS_TMP_DIR/a.mp3"
	[[ "$status" -eq 0 ]]
	local calls="$(<"$BATS_TMP_DIR/curl-calls")"
	[[ "$calls" == *"language=en"* ]]
	[[ "$calls" != *"language=auto"* ]]
}

@test "sends language fr with --french" {
	bats_run_zsh "subtitle-generate --french $BATS_TMP_DIR/a.mp3"
	[[ "$status" -eq 0 ]]
	local calls="$(<"$BATS_TMP_DIR/curl-calls")"
	[[ "$calls" == *"language=fr"* ]]
	[[ "$calls" != *"language=auto"* ]]
}

@test "errors when both language flags are given" {
	bats_run_zsh "subtitle-generate --english --french $BATS_TMP_DIR/a.mp3"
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
	bats_run_zsh "subtitle-generate $BATS_TMP_DIR/a.mp3"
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
	bats_run_zsh "subtitle-generate $BATS_TMP_DIR/a.mp3"
	[[ "$status" -eq 0 ]]
	[[ -s "$BATS_TMP_DIR/a.srt" ]]
}

# Existing output

@test "fails on an existing srt, and leaves it untouched" {
	echo "old" >"$BATS_TMP_DIR/a.srt"
	bats_run_zsh "subtitle-generate $BATS_TMP_DIR/a.mp3"
	[[ "$status" -eq 1 ]]
	[[ "$output" == *"already exists"* ]]
	[[ "$output" == *"--force"* ]]
	[[ "$(<"$BATS_TMP_DIR/a.srt")" == "old" ]]
	[[ ! -e "$BATS_TMP_DIR/curl-calls" ]]
}

@test "overwrites an existing srt with --force" {
	echo "old" >"$BATS_TMP_DIR/a.srt"
	bats_run_zsh "subtitle-generate --force $BATS_TMP_DIR/a.mp3"
	[[ "$status" -eq 0 ]]
	[[ "$(<"$BATS_TMP_DIR/a.srt")" == *"Hello"* ]]
}

@test "overwrites an existing srt with -f" {
	echo "old" >"$BATS_TMP_DIR/a.srt"
	bats_run_zsh "subtitle-generate -f $BATS_TMP_DIR/a.mp3"
	[[ "$status" -eq 0 ]]
	[[ "$(<"$BATS_TMP_DIR/a.srt")" == *"Hello"* ]]
}

# Failures

@test "leaves no partial output when the API fails" {
	curl() { return 22; }
	bats_mock curl
	bats_run_zsh "subtitle-generate $BATS_TMP_DIR/a.mp3"
	[[ "$status" -eq 1 ]]
	[[ "$output" == *"a.mp3"* ]]
	# No srt, and no hidden temp file
	[[ "$(find "$BATS_TMP_DIR" -name '*.srt' -o -name '*.tmp*' | wc --lines)" -eq 0 ]]
}

@test "leaves no partial output when ffmpeg fails" {
	ffmpeg() { return 1; }
	bats_mock ffmpeg
	bats_run_zsh "subtitle-generate $BATS_TMP_DIR/a.mp3"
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
	bats_run_zsh "subtitle-generate $BATS_TMP_DIR/a.mp3 $BATS_TMP_DIR/b.wav $BATS_TMP_DIR/c.mp3"
	[[ "$status" -eq 1 ]]
	[[ -s "$BATS_TMP_DIR/a.srt" ]]
	[[ ! -e "$BATS_TMP_DIR/b.srt" ]]
	[[ ! -e "$BATS_TMP_DIR/c.srt" ]]
	[[ "$(wc --lines <"$BATS_TMP_DIR/curl-calls")" -eq 2 ]]
}

@test "fails when the API answers without segments" {
	curl() { echo '{"error":"nope"}'; }
	bats_mock curl
	bats_run_zsh "subtitle-generate $BATS_TMP_DIR/a.mp3"
	[[ "$status" -eq 1 ]]
	[[ ! -e "$BATS_TMP_DIR/a.srt" ]]
}

@test "fails with a clear message when the secret is missing" {
	secret-read() { return 1; }
	bats_mock secret-read
	bats_run_zsh "subtitle-generate $BATS_TMP_DIR/a.mp3"
	[[ "$status" -eq 1 ]]
	[[ "$output" == *"TOGETHER_AI_API_KEY_STT"* ]]
	[[ ! -e "$BATS_TMP_DIR/a.srt" ]]
	[[ ! -e "$BATS_TMP_DIR/curl-calls" ]]
}

# Validation

@test "rejects an unsupported extension, and lists the supported ones" {
	bats_run_zsh "subtitle-generate $BATS_TMP_DIR/d.ogg"
	[[ "$status" -eq 1 ]]
	[[ "$output" == *"d.ogg"* ]]
	[[ "$output" == *"mp3"* ]]
	[[ "$output" == *"wav"* ]]
}

@test "rejects a missing file" {
	bats_run_zsh "subtitle-generate $BATS_TMP_DIR/missing.mp3"
	[[ "$status" -eq 1 ]]
	[[ "$output" == *"missing.mp3"* ]]
}

@test "rejects no input" {
	bats_run_zsh "subtitle-generate"
	[[ "$status" -eq 1 ]]
	[[ "$output" == *"No input"* ]]
}

@test "validates every input before the first conversion" {
	bats_run_zsh "subtitle-generate $BATS_TMP_DIR/a.mp3 $BATS_TMP_DIR/d.ogg"
	[[ "$status" -eq 1 ]]
	[[ ! -e "$BATS_TMP_DIR/a.srt" ]]
	[[ ! -e "$BATS_TMP_DIR/ffmpeg-calls" ]]
}

# mkv

@test "transcribes an mkv input like an mp4, never reading its subtitle tracks" {
	bats_run_zsh "subtitle-generate $BATS_TMP_DIR/f.mkv"
	[[ "$status" -eq 0 ]]
	[[ "$(<"$BATS_TMP_DIR/f.srt")" == $'1\n00:00:00,000 --> 00:00:01,500\nHello' ]]
	[[ "$(<"$BATS_TMP_DIR/ffmpeg-calls")" == *"-vn"* ]]
	[[ "$(<"$BATS_TMP_DIR/ffmpeg-calls")" != *"-map 0:s"* ]]
	[[ -e "$BATS_TMP_DIR/curl-calls" ]]
}

@test "writes the srt at the --output path" {
	bats_run_zsh "subtitle-generate --output $BATS_TMP_DIR/other.srt $BATS_TMP_DIR/a.mp3"
	[[ "$status" -eq 0 ]]
	[[ -s "$BATS_TMP_DIR/other.srt" ]]
	[[ ! -e "$BATS_TMP_DIR/a.srt" ]]
}

@test "keeps an existing --output file without --force" {
	echo "old" >"$BATS_TMP_DIR/other.srt"
	bats_run_zsh "subtitle-generate --output $BATS_TMP_DIR/other.srt $BATS_TMP_DIR/a.mp3"
	[[ "$status" -eq 1 ]]
	[[ "$(<"$BATS_TMP_DIR/other.srt")" == "old" ]]
}

@test "refuses --output with several inputs" {
	bats_run_zsh "subtitle-generate --output $BATS_TMP_DIR/other.srt $BATS_TMP_DIR/a.mp3 $BATS_TMP_DIR/b.wav"
	[[ "$status" -eq 1 ]]
	[[ "$output" == *"--output only works with one input"* ]]
	[[ ! -e "$BATS_TMP_DIR/other.srt" ]]
}
