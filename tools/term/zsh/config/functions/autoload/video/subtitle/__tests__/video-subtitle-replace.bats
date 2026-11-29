bats_load_library 'helper'

# Generated once, read-only master: one MKV with French and English tracks.
# Each test works on its own copy.
setup_file() {
	export MASTER_DIR="$(mktemp --directory)"
	printf '1\n00:00:00,000 --> 00:00:00,500\nBonjour\n' >"$MASTER_DIR/fr.srt"
	printf '1\n00:00:00,000 --> 00:00:00,500\nHello\n' >"$MASTER_DIR/en.srt"
	printf '1\n00:00:00,000 --> 00:00:00,500\nGoodbye\n' >"$MASTER_DIR/new-en.srt"
	ffmpeg \
		-loglevel error \
		-f lavfi -i "testsrc=duration=1:size=64x48:rate=10" \
		-f lavfi -i "sine=duration=1" \
		-i "$MASTER_DIR/fr.srt" \
		-i "$MASTER_DIR/en.srt" \
		-map 0 -map 1 -map 2 -map 3 \
		-c:v libx264 -pix_fmt yuv420p -c:a aac -c:s srt \
		-metadata:s:s:0 language=fre -metadata:s:s:0 title="Français" \
		-metadata:s:s:1 language=eng -metadata:s:s:1 title="English" \
		"$MASTER_DIR/both.mkv"
}

teardown_file() {
	rm --recursive --force "$MASTER_DIR"
}

setup() {
	bats_tmp_dir
	cp "$MASTER_DIR"/*.srt "$MASTER_DIR"/*.mkv "$BATS_TMP_DIR/"
}

# Print the text of the cues of the subtitle track at the given index
cues() {
	ffmpeg -loglevel error -i "$1" -map "0:s:$2" -f srt - | grep --invert-match --extended-regexp '^[0-9]+$|-->|^$'
}

@test "changes the cues of one track and keeps the others" {
	bats_run_zsh "video-subtitle-replace $BATS_TMP_DIR/both.mkv --subtitlePath $BATS_TMP_DIR/new-en.srt --subtitleLang en"
	[[ "$status" -eq 0 ]]

	[[ "$(cues "$BATS_TMP_DIR/both.mkv" 1)" == "Goodbye" ]]
	[[ "$(cues "$BATS_TMP_DIR/both.mkv" 0)" == "Bonjour" ]]

	bats_run_zsh "video-subtitle-list $BATS_TMP_DIR/both.mkv"
	[[ "$(jq --compact-output '[.[] | {language, title}]' <<<"$output")" == '[{"language":"fre","title":"Français"},{"language":"eng","title":"English"}]' ]]

	bats_run_zsh "video-info $BATS_TMP_DIR/both.mkv | jq '[.streams[].codec_type] | sort | join(\",\")'"
	[[ "$output" == '"audio,subtitle,subtitle,video"' ]]
}

@test "fails without touching the file when the track is missing" {
	local before="$(sha256sum "$BATS_TMP_DIR/both.mkv")"

	bats_run_zsh "video-subtitle-replace $BATS_TMP_DIR/both.mkv --subtitlePath $BATS_TMP_DIR/new-en.srt --subtitleLang en --subtitleName Missing"
	[[ "$status" -ne 0 ]]
	[[ "$output" == *"no such subtitle track"* ]]
	[[ "$(sha256sum "$BATS_TMP_DIR/both.mkv")" == "$before" ]]
}

@test "leaves the original intact and no temporary file when the remux fails" {
	printf 'not a subtitle' >"$BATS_TMP_DIR/broken.srt"
	local before="$(sha256sum "$BATS_TMP_DIR/both.mkv")"

	bats_run_zsh "video-subtitle-replace $BATS_TMP_DIR/both.mkv --subtitlePath $BATS_TMP_DIR/broken.srt --subtitleLang en"
	[[ "$status" -ne 0 ]]
	[[ "$(sha256sum "$BATS_TMP_DIR/both.mkv")" == "$before" ]]
	[[ "$(find "$BATS_TMP_DIR" -name "*.tmp.*" | wc --lines)" -eq 0 ]]
}
