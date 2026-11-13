bats_load_library 'helper'

setup() {
  bats_tmp_dir
  UNFORMATTED=$'local function foo()\n        return 1\nend\n'
  FORMATTED=$'local function foo()\n  return 1\nend\n'
}

@test "rewrites a badly indented file in place with 2 spaces" {
  local file="$BATS_TMP_DIR/foo.lua"
  printf '%s' "$UNFORMATTED" > "$file"

  bats_run_zsh "lua-fix $file"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "" ]]
  [[ "$(cat "$file")" == "${FORMATTED%$'\n'}" ]]
}

@test "expands directories and skips non-Lua files silently" {
  local dir="$BATS_TMP_DIR/pkg"
  mkdir -p "$dir"
  printf '%s' "$UNFORMATTED" > "$dir/a.lua"
  printf '%s' "$UNFORMATTED" > "$dir/notes.txt"

  bats_run_zsh "lua-fix $dir"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "" ]]
  [[ "$(cat "$dir/a.lua")" == "${FORMATTED%$'\n'}" ]]
  [[ "$(cat "$dir/notes.txt")" == "${UNFORMATTED%$'\n'}" ]]
}

@test "--stdout prints fixed code and leaves the file untouched" {
  local file="$BATS_TMP_DIR/foo.lua"
  printf '%s' "$UNFORMATTED" > "$file"

  bats_run_zsh "lua-fix --stdout $file"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "${FORMATTED%$'\n'}" ]]
  [[ "$(cat "$file")" == "${UNFORMATTED%$'\n'}" ]]
}

@test "--original-path formats a temp file using the config of the real path" {
  local file="$BATS_TMP_DIR/.conform.123.foo"
  touch "$BATS_TMP_DIR/foo.lua"
  printf '%s' "$UNFORMATTED" > "$file"

  bats_run_zsh "lua-fix --stdout --original-path $BATS_TMP_DIR/foo.lua $file"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "${FORMATTED%$'\n'}" ]]
}

@test "--original-path formats a temp copy with no .lua extension in place" {
  local file="$BATS_TMP_DIR/.conform.123.foo"
  touch "$BATS_TMP_DIR/foo.lua"
  printf '%s' "$UNFORMATTED" > "$file"

  bats_run_zsh "lua-fix --original-path $BATS_TMP_DIR/foo.lua $file"
  [[ "$status" -eq 0 ]]
  [[ "$(cat "$file")" == "${FORMATTED%$'\n'}" ]]
}

@test "--stdout exits 1 with several files" {
  local file1="$BATS_TMP_DIR/a.lua"
  local file2="$BATS_TMP_DIR/b.lua"
  printf '%s' "$UNFORMATTED" > "$file1"
  printf '%s' "$UNFORMATTED" > "$file2"

  bats_run_zsh "lua-fix --stdout $file1 $file2"
  [[ "$status" -eq 1 ]]
}

@test "--stdout exits 1 with a directory" {
  local dir="$BATS_TMP_DIR/pkg"
  mkdir -p "$dir"

  bats_run_zsh "lua-fix --stdout $dir"
  [[ "$status" -eq 1 ]]
}

@test "--original-path exits 1 with several files" {
  local file1="$BATS_TMP_DIR/a.lua"
  local file2="$BATS_TMP_DIR/b.lua"
  printf '%s' "$UNFORMATTED" > "$file1"
  printf '%s' "$UNFORMATTED" > "$file2"

  bats_run_zsh "lua-fix --original-path $file1 $file1 $file2"
  [[ "$status" -eq 1 ]]
}

@test "--original-path exits 1 with a directory" {
  local dir="$BATS_TMP_DIR/pkg"
  mkdir -p "$dir"

  bats_run_zsh "lua-fix --original-path $dir/foo.lua $dir"
  [[ "$status" -eq 1 ]]
}
