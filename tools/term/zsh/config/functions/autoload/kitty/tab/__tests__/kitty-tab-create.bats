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

@test "--var: passes each user variable to kitty-remote launch" {
  kitty-remote() { printf "%s\n" "$@" >"$BATS_TMP_DIR/kitty-args"; }
  bats_mock kitty-remote

  bats_run_zsh "kitty-tab-create 'My Tab' --var tangent=1 --var other=2"

  [[ "$status" -eq 0 ]]
  grep -qx -- "--var" "$BATS_TMP_DIR/kitty-args"
  grep -qx "tangent=1" "$BATS_TMP_DIR/kitty-args"
  grep -qx "other=2" "$BATS_TMP_DIR/kitty-args"
}

@test "no --var: passes no user variable to kitty-remote launch" {
  kitty-remote() { printf "%s\n" "$@" >"$BATS_TMP_DIR/kitty-args"; }
  bats_mock kitty-remote

  bats_run_zsh "kitty-tab-create 'My Tab'"

  [[ "$status" -eq 0 ]]
  run ! grep -qx -- "--var" "$BATS_TMP_DIR/kitty-args"
}

@test "--watcher: passes each watcher file to kitty-remote launch" {
  kitty-remote() { printf "%s\n" "$@" >"$BATS_TMP_DIR/kitty-args"; }
  bats_mock kitty-remote

  bats_run_zsh "kitty-tab-create 'My Tab' --watcher /a/one.py --watcher /a/two.py"

  [[ "$status" -eq 0 ]]
  grep -qx -- "--watcher" "$BATS_TMP_DIR/kitty-args"
  grep -qx "/a/one.py" "$BATS_TMP_DIR/kitty-args"
  grep -qx "/a/two.py" "$BATS_TMP_DIR/kitty-args"
}

@test "no --watcher: passes no watcher to kitty-remote launch" {
  kitty-remote() { printf "%s\n" "$@" >"$BATS_TMP_DIR/kitty-args"; }
  bats_mock kitty-remote

  bats_run_zsh "kitty-tab-create 'My Tab'"

  [[ "$status" -eq 0 ]]
  run ! grep -qx -- "--watcher" "$BATS_TMP_DIR/kitty-args"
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
