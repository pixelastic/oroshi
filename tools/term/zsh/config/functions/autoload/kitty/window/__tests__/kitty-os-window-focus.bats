bats_load_library 'helper'

setup() {
	bats_tmp_dir
}

@test "asks kitty to focus the active window" {
	kitty-remote() { echo "$*" > "$BATS_TMP_DIR/remote-args"; }
	bats_mock kitty-remote

	bats_run_zsh "kitty-os-window-focus"

	[[ "$status" -eq 0 ]]
	[[ "$(cat "$BATS_TMP_DIR/remote-args")" == "focus-window" ]]
}

@test "returns failure when kitty-remote fails" {
	kitty-remote() { return 1; }
	bats_mock kitty-remote

	bats_run_zsh "kitty-os-window-focus"

	[[ "$status" -ne 0 ]]
}
