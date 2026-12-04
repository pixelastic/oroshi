bats_load_library 'helper'

# Generated once, read-only: a raw image and an image with a foreign Comment
setup_file() {
	export FIXTURE_DIR="$(mktemp --directory)"
	magick -size 64x64 plasma:fractal "$FIXTURE_DIR/raw.png"
	magick -size 64x64 plasma:fractal -set comment "written by someone else" "$FIXTURE_DIR/foreign.png"
}

teardown_file() {
	rm --recursive --force "$FIXTURE_DIR"
}

# Each test works on its own copy, since the library overwrites files
setup() {
	bats_tmp_dir
	bats_disable_worktree_aware
	libFile="${OROSHI_ROOT}/tools/term/zsh/config/functions/autoload/img/__lib/compressed.zsh"
	cp "$FIXTURE_DIR/raw.png" "$BATS_TMP_DIR/raw.png"
	cp "$FIXTURE_DIR/foreign.png" "$BATS_TMP_DIR/foreign.png"
}

@test "has returns false on a fresh image" {
	bats_run_zsh "source '$libFile' && hasCompressedMark '$BATS_TMP_DIR/raw.png'"
	[[ "$status" -eq 1 ]]
}

@test "add then has returns true" {
	bats_run_zsh "source '$libFile' && addCompressedMark '$BATS_TMP_DIR/raw.png' && hasCompressedMark '$BATS_TMP_DIR/raw.png'"
	[[ "$status" -eq 0 ]]
}

@test "remove after add makes has return false" {
	bats_run_zsh "source '$libFile' && addCompressedMark '$BATS_TMP_DIR/raw.png' && removeCompressedMark '$BATS_TMP_DIR/raw.png' && hasCompressedMark '$BATS_TMP_DIR/raw.png'"
	[[ "$status" -eq 1 ]]
}

@test "remove keeps a foreign Comment" {
	bats_run_zsh "source '$libFile' && removeCompressedMark '$BATS_TMP_DIR/foreign.png' && magick identify -format '%c' '$BATS_TMP_DIR/foreign.png'"
	[[ "$status" -eq 0 ]]
	[[ "$output" == "written by someone else" ]]
}

@test "remove on an unmarked image succeeds and changes nothing" {
	local before="$(cksum <"$BATS_TMP_DIR/raw.png")"
	bats_run_zsh "source '$libFile' && removeCompressedMark '$BATS_TMP_DIR/raw.png'"
	[[ "$status" -eq 0 ]]
	[[ "$(cksum <"$BATS_TMP_DIR/raw.png")" == "$before" ]]
}
