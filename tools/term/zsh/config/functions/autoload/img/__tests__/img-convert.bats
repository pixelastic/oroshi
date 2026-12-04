bats_load_library 'helper'

setup() {
	bats_disable_worktree_aware
	bats_tmp_dir
	# a.png and b.png are valid images, bad.png is not an image, c.jpg is a valid image
	magick -size 10x10 xc:red "$BATS_TMP_DIR/a.png"
	magick -size 10x10 xc:blue "$BATS_TMP_DIR/b.png"
	magick -size 10x10 xc:green "$BATS_TMP_DIR/c.jpg"
	echo "not an image" >"$BATS_TMP_DIR/bad.png"
}

# Several inputs

@test "converts each input next to its source with the new extension" {
	bats_run_zsh "img-convert --from png --to jpg $BATS_TMP_DIR/a.png $BATS_TMP_DIR/b.png"
	[[ "$status" -eq 0 ]]
	[[ -s "$BATS_TMP_DIR/a.jpg" ]]
	[[ -s "$BATS_TMP_DIR/b.jpg" ]]
}

@test "converts inputs in order" {
	# magick is mocked to log the name of each input it receives
	magick() {
		echo "${@[-2]:t}" >>"$BATS_TMP_DIR/calls"
		touch "${@[-1]}"
	}
	bats_mock magick

	bats_run_zsh "img-convert --from png --to jpg $BATS_TMP_DIR/b.png $BATS_TMP_DIR/a.png"
	[[ "$status" -eq 0 ]]
	[[ "$(cat "$BATS_TMP_DIR/calls")" == $'b.png\na.png' ]]
}

# Output

@test "writes to the --output path for one input" {
	bats_run_zsh "img-convert --from png --to jpg --output $BATS_TMP_DIR/custom.jpg $BATS_TMP_DIR/a.png"
	[[ "$status" -eq 0 ]]
	[[ -s "$BATS_TMP_DIR/custom.jpg" ]]
	[[ ! -e "$BATS_TMP_DIR/a.jpg" ]]
}

@test "fails with exit 1 when --output is used with several inputs" {
	bats_run_zsh "img-convert --from png --to jpg --output $BATS_TMP_DIR/custom.jpg $BATS_TMP_DIR/a.png $BATS_TMP_DIR/b.png"
	[[ "$status" -eq 1 ]]
	[[ "$output" == *"--output"* ]]
	[[ ! -e "$BATS_TMP_DIR/custom.jpg" ]]
}

@test "fails when the --output extension does not match --to" {
	bats_run_zsh "img-convert --from png --to jpg --output $BATS_TMP_DIR/custom.gif $BATS_TMP_DIR/a.png"
	[[ "$status" -eq 1 ]]
	[[ ! -e "$BATS_TMP_DIR/custom.gif" ]]
}

@test "infers --to from the --output extension" {
	bats_run_zsh "img-convert --output $BATS_TMP_DIR/custom.jpg $BATS_TMP_DIR/a.png"
	[[ "$status" -eq 0 ]]
	[[ -s "$BATS_TMP_DIR/custom.jpg" ]]
}

# Formats

@test "infers --from from each input extension" {
	bats_run_zsh "img-convert --to gif $BATS_TMP_DIR/a.png $BATS_TMP_DIR/c.jpg"
	[[ "$status" -eq 0 ]]
	[[ -s "$BATS_TMP_DIR/a.gif" ]]
	[[ -s "$BATS_TMP_DIR/c.gif" ]]
}

@test "fails when an input extension does not match --from" {
	bats_run_zsh "img-convert --from png --to gif $BATS_TMP_DIR/a.png $BATS_TMP_DIR/c.jpg"
	[[ "$status" -eq 1 ]]
	[[ "$output" == *"c.jpg"* ]]
	[[ ! -e "$BATS_TMP_DIR/a.gif" ]]
}

@test "fails when the format cannot be inferred" {
	bats_run_zsh "img-convert $BATS_TMP_DIR/a.png"
	[[ "$status" -eq 1 ]]
	[[ ! -e "$BATS_TMP_DIR/a.jpg" ]]
}

@test "fails before converting any file when the pair is not in the table, naming the pair" {
	bats_run_zsh "img-convert --to ico $BATS_TMP_DIR/a.png $BATS_TMP_DIR/c.jpg"
	[[ "$status" -eq 1 ]]
	[[ "$output" == *"jpg:ico"* ]]
	[[ ! -e "$BATS_TMP_DIR/a.ico" ]]
	[[ ! -e "$BATS_TMP_DIR/c.ico" ]]
}

@test "fails when the positional target is used" {
	bats_run_zsh "img-convert $BATS_TMP_DIR/a.png jpg"
	[[ "$status" -eq 1 ]]
	[[ ! -e "$BATS_TMP_DIR/a.jpg" ]]
}

# Inputs and outputs on disk

@test "fails with exit 1 and converts nothing when an input is missing" {
	bats_run_zsh "img-convert --from png --to jpg $BATS_TMP_DIR/a.png $BATS_TMP_DIR/missing.png"
	[[ "$status" -eq 1 ]]
	[[ "$output" == *"missing.png"* ]]
	[[ ! -e "$BATS_TMP_DIR/a.jpg" ]]
}

@test "skips an existing output with a message and exit 0" {
	echo "original" >"$BATS_TMP_DIR/a.jpg"
	bats_run_zsh "img-convert --from png --to jpg $BATS_TMP_DIR/a.png"
	[[ "$status" -eq 0 ]]
	[[ "$output" == *"a.jpg"* ]]
	[[ "$(cat "$BATS_TMP_DIR/a.jpg")" == "original" ]]
}

@test "overwrites an existing output with --force" {
	echo "original" >"$BATS_TMP_DIR/a.jpg"
	bats_run_zsh "img-convert --force --from png --to jpg $BATS_TMP_DIR/a.png"
	[[ "$status" -eq 0 ]]
	[[ "$(cat "$BATS_TMP_DIR/a.jpg")" != "original" ]]
}

@test "overwrites an existing output with -f" {
	echo "original" >"$BATS_TMP_DIR/a.jpg"
	bats_run_zsh "img-convert -f --from png --to jpg $BATS_TMP_DIR/a.png"
	[[ "$status" -eq 0 ]]
	[[ "$(cat "$BATS_TMP_DIR/a.jpg")" != "original" ]]
}

# Failures

@test "stops at the first failing file and does not convert the next ones" {
	bats_run_zsh "img-convert --from png --to jpg $BATS_TMP_DIR/a.png $BATS_TMP_DIR/bad.png $BATS_TMP_DIR/b.png"
	[[ "$status" -eq 1 ]]
	[[ -s "$BATS_TMP_DIR/a.jpg" ]]
	[[ ! -e "$BATS_TMP_DIR/b.jpg" ]]
}

@test "leaves no output file after a failed conversion" {
	bats_run_zsh "img-convert --from png --to jpg $BATS_TMP_DIR/bad.png"
	[[ "$status" -eq 1 ]]
	[[ ! -e "$BATS_TMP_DIR/bad.jpg" ]]
	# No temporary file is left either
	[[ "$(find "$BATS_TMP_DIR" -name "*tmp*" -type f)" == "" ]]
}

# Compressed mark

@test "the converted image of a marked image has no mark, including PNG to JPG" {
	local libFile="${OROSHI_ROOT}/tools/term/zsh/config/functions/autoload/img/__lib/compressed.zsh"
	bats_run_zsh "source '$libFile' && addCompressedMark $BATS_TMP_DIR/a.png && img-convert --to jpg $BATS_TMP_DIR/a.png && hasCompressedMark $BATS_TMP_DIR/a.jpg"
	[[ "$status" -eq 1 ]]
	[[ -s "$BATS_TMP_DIR/a.jpg" ]]
}
