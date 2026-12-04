bats_load_library 'helper'

setup() {
  bats_tmp_dir
}

@test "no --cmd: kitty-remote called with zsh" {
  kitty-remote() { echo "$*" >"$BATS_TMP_DIR/kitty-args"; }
  bats_mock kitty-remote

  bats_run_zsh "kitty-tab-create 'My Tab'"

  [[ "$status" -eq 0 ]]
  [[ "$(cat "$BATS_TMP_DIR/kitty-args")" == *" zsh" ]]
}

@test "--cmd: prefixes command with bin-zsh for autoload support" {
  kitty-remote() { echo "$*" >"$BATS_TMP_DIR/kitty-args"; }
  bats_mock kitty-remote

  bats_run_zsh "kitty-tab-create 'My Tab' --cmd 'kitty-helper-claude-start'"

  [[ "$status" -eq 0 ]]
  [[ "$(cat "$BATS_TMP_DIR/kitty-args")" == *"bin-zsh kitty-helper-claude-start" ]]
}

@test "--cmd with args: prefixes full command with bin-zsh" {
  kitty-remote() { echo "$*" >"$BATS_TMP_DIR/kitty-args"; }
  bats_mock kitty-remote

  bats_run_zsh "kitty-tab-create 'My Tab' --cmd 'kitty-helper-claude-start @/tmp/file.md'"

  [[ "$status" -eq 0 ]]
  [[ "$(cat "$BATS_TMP_DIR/kitty-args")" == *"bin-zsh kitty-helper-claude-start @/tmp/file.md" ]]
}

@test "--cmd with quoted args: keeps each quoted arg as a single word" {
  kitty-remote() { printf "%s\n" "$@" >"$BATS_TMP_DIR/kitty-args"; }
  bats_mock kitty-remote

  bats_run_zsh "kitty-tab-create 'My Tab' --cmd \"kitty-helper-claude-start '/ralph /tmp/it'\\''s plan'\""

  [[ "$status" -eq 0 ]]
  [[ "$(tail -n 2 "$BATS_TMP_DIR/kitty-args")" == $'kitty-helper-claude-start\n/ralph /tmp/it\'s plan' ]]
}

@test "usage: lists only the kind flags" {
  bats_run_zsh "kitty-tab-create"

  [[ "$status" -eq 2 ]]
  [[ "$output" == *"--cwd"* ]]
  [[ "$output" != *"--var"* ]]
  [[ "$output" != *"--watcher"* ]]
}

@test "--watcher: is not forwarded to kitty-remote launch" {
  kitty-remote() { printf "%s\n" "$@" >"$BATS_TMP_DIR/kitty-args"; }
  bats_mock kitty-remote

  bats_run_zsh "kitty-tab-create 'My Tab' --watcher /a/one.py"

  [[ "$status" -eq 0 ]]
  run ! grep -qx -- "--watcher" "$BATS_TMP_DIR/kitty-args"
}

@test "--var: is not forwarded to kitty-remote launch" {
  kitty-remote() { printf "%s\n" "$@" >"$BATS_TMP_DIR/kitty-args"; }
  bats_mock kitty-remote

  bats_run_zsh "kitty-tab-create 'My Tab' --var foo=bar"

  [[ "$status" -eq 0 ]]
  run ! grep -qx -- "--var" "$BATS_TMP_DIR/kitty-args"
}

@test "--sidequest: passes a sidequest user variable to kitty-remote launch" {
  kitty-remote() { printf "%s\n" "$@" >"$BATS_TMP_DIR/kitty-args"; }
  bats_mock kitty-remote

  bats_run_zsh "kitty-tab-create 'My Tab' --sidequest=a/b"

  [[ "$status" -eq 0 ]]
  grep -qx -- "--var" "$BATS_TMP_DIR/kitty-args"
  grep -qx "sidequest=a/b" "$BATS_TMP_DIR/kitty-args"
}

@test "no --sidequest: passes no sidequest user variable" {
  kitty-remote() { printf "%s\n" "$@" >"$BATS_TMP_DIR/kitty-args"; }
  bats_mock kitty-remote

  bats_run_zsh "kitty-tab-create 'My Tab'"

  [[ "$status" -eq 0 ]]
  run ! grep -q "sidequest=" "$BATS_TMP_DIR/kitty-args"
}

@test "--tangent: passes a tangent user variable to kitty-remote launch" {
  kitty-remote() { printf "%s\n" "$@" >"$BATS_TMP_DIR/kitty-args"; }
  bats_mock kitty-remote

  bats_run_zsh "kitty-tab-create 'My Tab' --tangent=x"

  [[ "$status" -eq 0 ]]
  grep -qx -- "--var" "$BATS_TMP_DIR/kitty-args"
  grep -qx "tangent=x" "$BATS_TMP_DIR/kitty-args"
}

@test "no --tangent: passes no tangent user variable" {
  kitty-remote() { printf "%s\n" "$@" >"$BATS_TMP_DIR/kitty-args"; }
  bats_mock kitty-remote

  bats_run_zsh "kitty-tab-create 'My Tab'"

  [[ "$status" -eq 0 ]]
  run ! grep -q "tangent=" "$BATS_TMP_DIR/kitty-args"
}

@test "--worker: passes a worker user variable to kitty-remote launch" {
  kitty-remote() { printf "%s\n" "$@" >"$BATS_TMP_DIR/kitty-args"; }
  bats_mock kitty-remote

  bats_run_zsh "kitty-tab-create 'My Tab' --worker=x"

  [[ "$status" -eq 0 ]]
  grep -qx -- "--var" "$BATS_TMP_DIR/kitty-args"
  grep -qx "worker=x" "$BATS_TMP_DIR/kitty-args"
}

@test "no --worker: passes no worker user variable" {
  kitty-remote() { printf "%s\n" "$@" >"$BATS_TMP_DIR/kitty-args"; }
  bats_mock kitty-remote

  bats_run_zsh "kitty-tab-create 'My Tab'"

  [[ "$status" -eq 0 ]]
  run ! grep -q "worker=" "$BATS_TMP_DIR/kitty-args"
}

# Mocks a requester tab (id 2) and an active tab (id 1) when the requester is
# inactive, or one shared tab (id 1) when it is active. Logs each kitty-remote
# call, one per line, in $BATS_TMP_DIR/kitty-calls
mock_kitty_tabs() {
  local requesterTabId="$1"

  kitty-remote() { printf "%s\n" "$*" >>"$BATS_TMP_DIR/kitty-calls"; }
  kitty-window-tab-id() { echo "$MOCK_REQUESTER_TAB_ID"; }
  kitty-tab-id() { echo 1; }
  bats_mock kitty-remote kitty-window-tab-id kitty-tab-id
  bats_mock_env KITTY_WINDOW_ID 7
  bats_mock_env MOCK_REQUESTER_TAB_ID "$requesterTabId"
}

@test "requester inactive: focuses the requester tab, launches, then refocuses the active tab" {
  mock_kitty_tabs 2

  bats_run_zsh "kitty-tab-create 'My Tab'"

  [[ "$status" -eq 0 ]]
  [[ "$(sed -n 1p "$BATS_TMP_DIR/kitty-calls")" == "focus-tab --match id:2" ]]
  [[ "$(sed -n 3p "$BATS_TMP_DIR/kitty-calls")" == "focus-tab --match id:1" ]]
}

@test "requester inactive: launches between the two focus calls" {
  mock_kitty_tabs 2

  bats_run_zsh "kitty-tab-create 'My Tab'"

  [[ "$status" -eq 0 ]]
  [[ "$(sed -n 2p "$BATS_TMP_DIR/kitty-calls")" == "launch "* ]]
  [[ "$(wc -l <"$BATS_TMP_DIR/kitty-calls")" -eq 3 ]]
}

@test "requester active: launches without any focus-tab call" {
  mock_kitty_tabs 1

  bats_run_zsh "kitty-tab-create 'My Tab'"

  [[ "$status" -eq 0 ]]
  [[ "$(cat "$BATS_TMP_DIR/kitty-calls")" == "launch "* ]]
  run ! grep -q "focus-tab" "$BATS_TMP_DIR/kitty-calls"
}

@test "--focus: focuses the requester tab, launches, and does not refocus the previous tab" {
  mock_kitty_tabs 2

  bats_run_zsh "kitty-tab-create 'My Tab' --focus"

  [[ "$status" -eq 0 ]]
  [[ "$(sed -n 1p "$BATS_TMP_DIR/kitty-calls")" == "focus-tab --match id:2" ]]
  [[ "$(sed -n 2p "$BATS_TMP_DIR/kitty-calls")" == "launch "* ]]
  [[ "$(wc -l <"$BATS_TMP_DIR/kitty-calls")" -eq 2 ]]
}
