bats_load_library 'helper'

# Replaces the Python interpreter that runs subliminal's API. The fake logs its
# arguments, fails when FAKE_FAIL is set, prints the canned candidates, and
# writes SRT files into the folder passed to --download.
setup() {
	bats_tmp_dir
	export FAKE_CALLS="$BATS_TMP_DIR/calls"
	export FAKE_RESPONSE="$BATS_TMP_DIR/response.json"
	export SUBTITLE_SEARCH_PYTHON="$BATS_TMP_DIR/fake-python"
	cat >"$SUBTITLE_SEARCH_PYTHON" <<-'EOF'
		#!/usr/bin/env zsh
		print -- "$@" >>"$FAKE_CALLS"
		if [[ -n "$FAKE_FAIL" ]]; then
		  print -u2 -- "provider exploded"
		  exit 1
		fi
		cat "$FAKE_RESPONSE"
		local downloadDir="${argv[(i)--download]}"
		if (( downloadDir < $# )); then
		  print -- "1" >"${argv[downloadDir + 1]}/one.en.srt"
		  print -- "2" >"${argv[downloadDir + 1]}/two.en.srt"
		fi
	EOF
	chmod +x "$SUBTITLE_SEARCH_PYTHON"
	touch "$BATS_TMP_DIR/video.mkv"
	printf '%s\n' '[]' >"$FAKE_RESPONSE"
}

@test "prints candidates ranked by score" {
	cat >"$FAKE_RESPONSE" <<-'EOF'
		[
		  {"provider": "podnapisi", "id": "a", "score": 40},
		  {"provider": "opensubtitles", "id": "b", "score": 90},
		  {"provider": "tvsubtitles", "id": "c", "score": 65}
		]
	EOF
	bats_run_zsh "subtitle-search $BATS_TMP_DIR/video.mkv | jq --compact-output 'map(.id)'"
	[[ "$status" -eq 0 ]]
	[[ "$output" == '["b","c","a"]' ]]
}

@test "keeps the provider and the score of each candidate" {
	printf '%s\n' '[{"provider": "podnapisi", "id": "a", "score": 40}]' >"$FAKE_RESPONSE"
	bats_run_zsh "subtitle-search $BATS_TMP_DIR/video.mkv | jq --compact-output '.[0] | [.provider, .score]'"
	[[ "$output" == '["podnapisi",40]' ]]
}

@test "passes the requested language to subliminal" {
	bats_run_zsh "subtitle-search $BATS_TMP_DIR/video.mkv --language fr"
	[[ "$status" -eq 0 ]]
	[[ "$(<"$FAKE_CALLS")" == *"--language fr"* ]]
}

@test "defaults to English" {
	bats_run_zsh "subtitle-search $BATS_TMP_DIR/video.mkv"
	[[ "$status" -eq 0 ]]
	[[ "$(<"$FAKE_CALLS")" == *"--language en"* ]]
}

@test "prints an empty list and exits 0 when there is no candidate" {
	bats_run_zsh "subtitle-search $BATS_TMP_DIR/video.mkv"
	[[ "$status" -eq 0 ]]
	[[ "$output" == "[]" ]]
}

@test "fails with a clear error when subliminal fails" {
	export FAKE_FAIL=1
	bats_run_zsh "subtitle-search $BATS_TMP_DIR/video.mkv"
	[[ "$status" -ne 0 ]]
	[[ "$output" == *"subtitle-search: subliminal failed"* ]]
	[[ "$output" == *"provider exploded"* ]]
}

@test "fails when the video does not exist" {
	bats_run_zsh "subtitle-search $BATS_TMP_DIR/missing.mkv"
	[[ "$status" -ne 0 ]]
	[[ "$output" == *"cannot find"* ]]
}

@test "writes the SRT files into the download folder" {
	bats_run_zsh "subtitle-search $BATS_TMP_DIR/video.mkv --download $BATS_TMP_DIR/out"
	[[ "$status" -eq 0 ]]
	[[ -f "$BATS_TMP_DIR/out/one.en.srt" ]]
	[[ -f "$BATS_TMP_DIR/out/two.en.srt" ]]
}

@test "does not download without the download option" {
	bats_run_zsh "subtitle-search $BATS_TMP_DIR/video.mkv"
	[[ "$(<"$FAKE_CALLS")" != *"--download"* ]]
}
