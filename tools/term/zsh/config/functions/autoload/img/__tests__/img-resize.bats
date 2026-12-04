bats_load_library 'helper'

# Generated once, read-only: a 64x64 PNG
setup_file() {
	export FIXTURE_DIR="$(mktemp --directory)"
	magick -size 64x64 plasma:fractal "$FIXTURE_DIR/raw.png"
}

teardown_file() {
	rm --recursive --force "$FIXTURE_DIR"
}

# Each test works on its own copy, since the scripts overwrite the file
setup() {
	bats_tmp_dir
	bats_disable_worktree_aware
	libFile="${OROSHI_ROOT}/tools/term/zsh/config/functions/autoload/img/__lib/compressed.zsh"
	cp "$FIXTURE_DIR/raw.png" "$BATS_TMP_DIR/raw.png"
}

@test "resizing a marked image removes the mark" {
	bats_run_zsh "source '$libFile' && addCompressedMark '$BATS_TMP_DIR/raw.png' && img-resize '$BATS_TMP_DIR/raw.png' 32 && img-is-compressed '$BATS_TMP_DIR/raw.png'"
	[[ "$status" -eq 1 ]]
}

@test "compress, resize, recompress does not print Already compressed" {
	bats_run_zsh "img-min '$BATS_TMP_DIR/raw.png' && img-resize '$BATS_TMP_DIR/raw.png' 32 && img-min '$BATS_TMP_DIR/raw.png'"
	[[ "$output" != *"Already compressed"* ]]
}

@test "the recompressed image is marked again" {
	bats_run_zsh "img-min '$BATS_TMP_DIR/raw.png' && img-resize '$BATS_TMP_DIR/raw.png' 32 && md5sum '$BATS_TMP_DIR/raw.png' && img-min '$BATS_TMP_DIR/raw.png' && md5sum '$BATS_TMP_DIR/raw.png' && img-is-compressed '$BATS_TMP_DIR/raw.png'"
	[[ "$status" -eq 0 ]]

	# The file must have been rewritten by the second compression
	local checksums
	mapfile -t checksums < <(echo "$output" | grep --only-matching --extended-regexp '^[0-9a-f]{32}')
	[[ "${checksums[0]}" != "${checksums[1]}" ]]
}

@test "a foreign Comment survives the resize" {
	magick "$BATS_TMP_DIR/raw.png" -set comment "foreign" "$BATS_TMP_DIR/raw.png"
	bats_run_zsh "img-resize '$BATS_TMP_DIR/raw.png' 32 && exiftool -s3 -Comment '$BATS_TMP_DIR/raw.png'"
	[[ "$output" == *"foreign"* ]]
}
