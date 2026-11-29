bats_load_library 'helper'

# Generated once, read-only master: one MKV with French and English tracks.
# Each test works on its own copy.
setup_file() {
	export MASTER_DIR="$(mktemp --directory)"
	printf '1\n00:00:00,000 --> 00:00:00,500\nBonjour\n' >"$MASTER_DIR/fr.srt"
	printf '1\n00:00:00,000 --> 00:00:00,500\nHello\n' >"$MASTER_DIR/en.srt"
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
	cp "$MASTER_DIR"/*.mkv "$BATS_TMP_DIR/"
}

@test "drops one track and keeps video, audio and the other subtitles" {
	bats_run_zsh "video-subtitle-remove $BATS_TMP_DIR/both.mkv --subtitleLang fr"
	[[ "$status" -eq 0 ]]

	bats_run_zsh "video-subtitle-list $BATS_TMP_DIR/both.mkv"
	[[ "$(jq --compact-output '[.[] | {language, title}]' <<<"$output")" == '[{"language":"eng","title":"English"}]' ]]

	bats_run_zsh "video-info $BATS_TMP_DIR/both.mkv | jq '[.streams[].codec_type] | sort | join(\",\")'"
	[[ "$output" == '"audio,subtitle,video"' ]]
}

@test "fails without touching the file when the track is missing" {
	local before="$(sha256sum "$BATS_TMP_DIR/both.mkv")"

	bats_run_zsh "video-subtitle-remove $BATS_TMP_DIR/both.mkv --subtitleLang fr --subtitleName Missing"
	[[ "$status" -ne 0 ]]
	[[ "$output" == *"no such subtitle track"* ]]
	[[ "$(sha256sum "$BATS_TMP_DIR/both.mkv")" == "$before" ]]
}
