bats_load_library 'helper'

# Generated once, read-only: one MKV with two subtitle tracks, one without
setup_file() {
	export FIXTURE_DIR="$(mktemp --directory)"
	printf '1\n00:00:00,000 --> 00:00:00,500\nBonjour\n' >"$FIXTURE_DIR/fr.srt"
	printf '1\n00:00:00,000 --> 00:00:00,500\nHello\n' >"$FIXTURE_DIR/en.srt"
	ffmpeg \
		-loglevel error \
		-f lavfi -i "testsrc=duration=1:size=64x48:rate=10" \
		-i "$FIXTURE_DIR/fr.srt" \
		-i "$FIXTURE_DIR/en.srt" \
		-map 0 -map 1 -map 2 \
		-c:v libx264 -pix_fmt yuv420p -c:s srt \
		-metadata:s:s:0 language=fre -metadata:s:s:0 title="Français" \
		-metadata:s:s:1 language=eng -metadata:s:s:1 title="English" \
		"$FIXTURE_DIR/subs.mkv"
	ffmpeg \
		-loglevel error \
		-f lavfi -i "testsrc=duration=1:size=64x48:rate=10" \
		-c:v libx264 -pix_fmt yuv420p \
		"$FIXTURE_DIR/plain.mkv"
}

teardown_file() {
	rm --recursive --force "$FIXTURE_DIR"
}

@test "lists every subtitle track with its tag and title" {
	bats_run_zsh "video-subtitle-list $FIXTURE_DIR/subs.mkv"
	[[ "$status" -eq 0 ]]
	[[ "$(jq --compact-output '[.[] | {language, title, codec}]' <<<"$output")" == '[{"language":"fre","title":"Français","codec":"subrip"},{"language":"eng","title":"English","codec":"subrip"}]' ]]
	[[ "$(jq --raw-output '[.[].index] | join(",")' <<<"$output")" == "0,1" ]]
}

@test "prints an empty list for a video without subtitles" {
	bats_run_zsh "video-subtitle-list $FIXTURE_DIR/plain.mkv"
	[[ "$status" -eq 0 ]]
	[[ "$(jq --compact-output '.' <<<"$output")" == "[]" ]]
}

@test "fails with a clear error for a missing file" {
	bats_run_zsh "video-subtitle-list $FIXTURE_DIR/nope.mkv"
	[[ "$status" -ne 0 ]]
	[[ "$output" == *"nope.mkv"* ]]
}
