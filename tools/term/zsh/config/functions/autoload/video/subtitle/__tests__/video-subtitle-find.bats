bats_load_library 'helper'

# Generated once, read-only: one MKV with French and English tracks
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
}

teardown_file() {
	rm --recursive --force "$FIXTURE_DIR"
}

@test "prints the index of the track matching the language" {
	bats_run_zsh "video-subtitle-find $FIXTURE_DIR/subs.mkv --subtitleLang en"
	[[ "$status" -eq 0 ]]
	[[ "$output" == "1" ]]
}

@test "fails and prints nothing when the name does not match" {
	bats_run_zsh "video-subtitle-find $FIXTURE_DIR/subs.mkv --subtitleLang en --subtitleName Missing"
	[[ "$status" -ne 0 ]]
	[[ "$output" == "" ]]
}

@test "prints the index of the French track by default" {
	bats_run_zsh "video-subtitle-find $FIXTURE_DIR/subs.mkv"
	[[ "$status" -eq 0 ]]
	[[ "$output" == "0" ]]
}

@test "prints the index of the English track with --english" {
	bats_run_zsh "video-subtitle-find $FIXTURE_DIR/subs.mkv --english"
	[[ "$status" -eq 0 ]]
	[[ "$output" == "1" ]]
}

@test "prints the index of the French track with --french" {
	bats_run_zsh "video-subtitle-find $FIXTURE_DIR/subs.mkv --french"
	[[ "$status" -eq 0 ]]
	[[ "$output" == "0" ]]
}

@test "lets --subtitleLang win over --english" {
	bats_run_zsh "video-subtitle-find $FIXTURE_DIR/subs.mkv --english --subtitleLang fr"
	[[ "$status" -eq 0 ]]
	[[ "$output" == "0" ]]
}

@test "fails when --english and --french are both given" {
	bats_run_zsh "video-subtitle-find $FIXTURE_DIR/subs.mkv --english --french"
	[[ "$status" -ne 0 ]]
	[[ "$output" == *"--english and --french cannot be used together"* ]]
}

@test "fails and prints nothing when no track has the default language" {
	bats_run_zsh "video-subtitle-find $FIXTURE_DIR/subs.mkv --subtitleName Missing"
	[[ "$status" -ne 0 ]]
	[[ "$output" == "" ]]
}

@test "fails on an unknown language" {
	bats_run_zsh "video-subtitle-find $FIXTURE_DIR/subs.mkv --subtitleLang xx"
	[[ "$status" -ne 0 ]]
	[[ "$output" == *"Unknown subtitle language: xx"* ]]
}
