bats_load_library 'helper'

setup() {
  bats_tmp_dir
  bats_mock_env KITTY_WINDOW_ID ""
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

# Mocks a current tab (id given) and an active tab (id 1). The current tab is
# the active tab when both ids are 1. Logs each kitty-remote call, one per line,
# in $BATS_TMP_DIR/kitty-calls
mock_kitty_tabs() {
  local currentTabId="$1"

  kitty-remote() { printf "%s\n" "$*" >>"$BATS_TMP_DIR/kitty-calls"; }
  kitty-tab-current-id() { echo "$MOCK_CURRENT_TAB_ID"; }
  kitty-tab-active-id() { echo 1; }
  bats_mock kitty-remote kitty-tab-current-id kitty-tab-active-id
  bats_mock_env KITTY_WINDOW_ID 7
  bats_mock_env MOCK_CURRENT_TAB_ID "$currentTabId"
}

# Mocks `kitty-remote ls` with two tabs where no tab is_focused (OS Window in
# the background). Tab 1 is active, tab 2 holds window 7. Logs the other calls.
mock_kitty_unfocused() {
  jo -a \
    "$(jo -p id=1 is_active=true is_focused=false windows="$(jo -a "$(jo id=5)")")" \
    "$(jo -p id=2 is_active=false is_focused=false windows="$(jo -a "$(jo id=7)")")" \
    | jq --compact-output '[{tabs: .}]' >"$BATS_TMP_DIR/ls.json"

  kitty-remote() {
    [[ "$1" == "ls" ]] && { cat "$BATS_TMP_DIR/ls.json"; return 0; }
    printf "%s\n" "$*" >>"$BATS_TMP_DIR/kitty-calls"
  }
  bats_mock kitty-remote
  bats_mock_env KITTY_WINDOW_ID 7
}

@test "current tab inactive: focuses the current tab, launches, then refocuses the active tab" {
  mock_kitty_tabs 2

  bats_run_zsh "kitty-tab-create 'My Tab'"

  [[ "$status" -eq 0 ]]
  [[ "$(sed -n 1p "$BATS_TMP_DIR/kitty-calls")" == "focus-tab --match id:2" ]]
  [[ "$(sed -n 3p "$BATS_TMP_DIR/kitty-calls")" == "focus-tab --match id:1" ]]
}

@test "current tab inactive: launches between the two focus calls" {
  mock_kitty_tabs 2

  bats_run_zsh "kitty-tab-create 'My Tab'"

  [[ "$status" -eq 0 ]]
  [[ "$(sed -n 2p "$BATS_TMP_DIR/kitty-calls")" == "launch "* ]]
  [[ "$(wc -l <"$BATS_TMP_DIR/kitty-calls")" -eq 3 ]]
}

@test "current tab active: launches without any focus-tab call" {
  mock_kitty_tabs 1

  bats_run_zsh "kitty-tab-create 'My Tab'"

  [[ "$status" -eq 0 ]]
  [[ "$(cat "$BATS_TMP_DIR/kitty-calls")" == "launch "* ]]
  run ! grep -q "focus-tab" "$BATS_TMP_DIR/kitty-calls"
}

@test "--focus: focuses the current tab, launches, and does not refocus the active tab" {
  mock_kitty_tabs 2

  bats_run_zsh "kitty-tab-create 'My Tab' --focus"

  [[ "$status" -eq 0 ]]
  [[ "$(sed -n 1p "$BATS_TMP_DIR/kitty-calls")" == "focus-tab --match id:2" ]]
  [[ "$(sed -n 2p "$BATS_TMP_DIR/kitty-calls")" == "launch "* ]]
  [[ "$(wc -l <"$BATS_TMP_DIR/kitty-calls")" -eq 2 ]]
}

@test "no KITTY_WINDOW_ID: launches without any focus-tab call" {
  mock_kitty_tabs 2
  bats_mock_env KITTY_WINDOW_ID ""

  bats_run_zsh "kitty-tab-create 'My Tab'"

  [[ "$status" -eq 0 ]]
  [[ "$(cat "$BATS_TMP_DIR/kitty-calls")" == "launch "* ]]
}

@test "no tab is focused: creates the tab and exits 0" {
  mock_kitty_unfocused

  bats_run_zsh "kitty-tab-create 'My Tab'"

  [[ "$status" -eq 0 ]]
  [[ "$(sed -n 1p "$BATS_TMP_DIR/kitty-calls")" == "focus-tab --match id:2" ]]
  [[ "$(sed -n 2p "$BATS_TMP_DIR/kitty-calls")" == "launch "* ]]
  [[ "$(sed -n 3p "$BATS_TMP_DIR/kitty-calls")" == "focus-tab --match id:1" ]]
}

@test "active tab not found: creates no tab and exits non-zero" {
  mock_kitty_unfocused
  jq '.[0].tabs[].is_active = false' "$BATS_TMP_DIR/ls.json" >"$BATS_TMP_DIR/ls2.json"
  mv "$BATS_TMP_DIR/ls2.json" "$BATS_TMP_DIR/ls.json"

  bats_run_zsh "kitty-tab-create 'My Tab'"

  [[ "$status" -ne 0 ]]
  [[ ! -f "$BATS_TMP_DIR/kitty-calls" ]]
}
