bats_load_library 'helper'

# Generated once, read-only: a 64x64 PNG
setup_file() {
	export FIXTURE_DIR="$(mktemp --directory)"
	magick -size 64x64 plasma:fractal "$FIXTURE_DIR/raw.png"
}

teardown_file() {
	rm --recursive --force "$FIXTURE_DIR"
}

# Each test works on its own copy, since marking overwrites the file
setup() {
	bats_tmp_dir
	bats_disable_worktree_aware
	libFile="${OROSHI_ROOT}/tools/term/zsh/config/functions/autoload/img/__lib/compressed.zsh"
	cp "$FIXTURE_DIR/raw.png" "$BATS_TMP_DIR/raw.png"
}

@test "returns 1 on a raw image" {
	bats_run_zsh "img-is-compressed $BATS_TMP_DIR/raw.png"
	[[ "$status" -eq 1 ]]
}

@test "returns 0 on a marked image" {
	bats_run_zsh "source '$libFile' && addCompressedMark '$BATS_TMP_DIR/raw.png' && img-is-compressed '$BATS_TMP_DIR/raw.png'"
	[[ "$status" -eq 0 ]]
}
