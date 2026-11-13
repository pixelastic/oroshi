bats_load_library 'helper'

setup() {
  bats_tmp_dir
}

@test "exits 0 for a .lua file" {
  local file="$BATS_TMP_DIR/foo.lua"
  echo "return {}" > "$file"
  bats_run_zsh "is-lua $file"
  [[ "$status" -eq 0 ]]
}

@test "exits 1 for a .py file" {
  local file="$BATS_TMP_DIR/foo.py"
  echo "print('hi')" > "$file"
  bats_run_zsh "is-lua $file"
  [[ "$status" -eq 1 ]]
}

@test "exits 1 for a file with no extension" {
  local file="$BATS_TMP_DIR/my-script"
  echo "return {}" > "$file"
  bats_run_zsh "is-lua $file"
  [[ "$status" -eq 1 ]]
}

@test "exits 1 for a directory named foo.lua" {
  local dir="$BATS_TMP_DIR/foo.lua"
  mkdir -p "$dir"
  bats_run_zsh "is-lua $dir"
  [[ "$status" -eq 1 ]]
}

@test "exits 1 for a path that does not exist" {
  bats_run_zsh "is-lua $BATS_TMP_DIR/nonexistent.lua"
  [[ "$status" -eq 1 ]]
}
