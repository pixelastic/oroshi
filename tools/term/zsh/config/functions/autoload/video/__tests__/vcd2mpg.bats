bats_load_library 'helper'

setup() {
	bats_tmp_dir
	touch "$BATS_TMP_DIR/a.bin" "$BATS_TMP_DIR/a.cue"

	# Extract two sequences into the current folder, as vcdxrip does
	vcdxrip() {
		echo one >avseq01.mpg
		echo two >avseq02.mpg
		touch videocd.xml
	}
	bats_mock vcdxrip
}

# Run vcd2mpg from the folder of the input files
# zsh starts inside the repository, so it loads the helpers of this worktree
run_vcd2mpg() {
	cd "$BATS_TEST_DIRNAME" || return 1
	bats_run_zsh "cd $BATS_TMP_DIR; vcd2mpg $*"
	cd "$BATS_TMP_DIR" || return 1
}

@test "vcd2mpg writes the MPG sequences in a folder" {
	run_vcd2mpg "a.bin"
	[[ "$status" -eq 0 ]]
	[[ "$(cat a/a-01.mpg)" == "one" ]]
	[[ "$(cat a/a-02.mpg)" == "two" ]]
	[[ ! -e a/videocd.xml ]]
}

@test "vcd2mpg refuses a file that is not a .bin" {
	touch "$BATS_TMP_DIR/a.iso"
	run_vcd2mpg "a.iso"
	[[ "$status" -eq 1 ]]
	[[ "$output" == *"not a .bin"* ]]
	[[ ! -e a ]]
}
