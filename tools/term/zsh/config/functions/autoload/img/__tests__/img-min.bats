bats_load_library 'helper'

# Generated once, read-only:
# - raw.png: a 64x64 plasma, which img-min can shrink
# - optimal.png: a stripped 4-color checkerboard, which pngquant can only grow
setup_file() {
	export FIXTURE_DIR="$(mktemp --directory)"
	magick -size 64x64 plasma:fractal "$FIXTURE_DIR/raw.png"
	magick \
		-size 32x32 \
		pattern:checkerboard \
		-colors 4 \
		-define png:compression-level=9 \
		-define png:compression-strategy=1 \
		-strip \
		"$FIXTURE_DIR/optimal.png"
}

teardown_file() {
	rm --recursive --force "$FIXTURE_DIR"
}

# Each test works on its own copy, since the scripts overwrite the file
setup() {
	bats_tmp_dir
	bats_disable_worktree_aware
	cp "$FIXTURE_DIR/raw.png" "$BATS_TMP_DIR/raw.png"
	cp "$FIXTURE_DIR/optimal.png" "$BATS_TMP_DIR/optimal.png"
}

# The mark is the only change allowed, so the expected file is the source plus the mark
@test "an image that cannot shrink keeps its source bytes" {
	local libFile="${OROSHI_ROOT}/tools/term/zsh/config/functions/autoload/img/__lib/compressed.zsh"
	cp "$BATS_TMP_DIR/optimal.png" "$BATS_TMP_DIR/expected.png"
	bats_run_zsh "source '$libFile' && addCompressedMark '$BATS_TMP_DIR/expected.png'"
	[[ "$status" -eq 0 ]]

	bats_run_zsh "img-min '$BATS_TMP_DIR/optimal.png'"
	[[ "$status" -eq 0 ]]
	cmp "$BATS_TMP_DIR/optimal.png" "$BATS_TMP_DIR/expected.png"
}

@test "an image that cannot shrink gets the mark" {
	bats_run_zsh "img-min '$BATS_TMP_DIR/optimal.png' && img-is-compressed '$BATS_TMP_DIR/optimal.png'"
	[[ "$status" -eq 0 ]]
}

@test "an image that cannot shrink is reported as already optimal" {
	bats_run_zsh "img-min '$BATS_TMP_DIR/optimal.png'"
	[[ "$output" == *"already optimal"* ]]
}

@test "a compressible image still shrinks and gets the mark" {
	local before="$(stat --format=%s "$BATS_TMP_DIR/raw.png")"
	bats_run_zsh "img-min '$BATS_TMP_DIR/raw.png' && img-is-compressed '$BATS_TMP_DIR/raw.png'"
	[[ "$status" -eq 0 ]]
	[[ "$(stat --format=%s "$BATS_TMP_DIR/raw.png")" -lt "$before" ]]
}
