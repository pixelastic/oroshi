bats_load_library 'helper'

setup() {
  bats_tmp_dir

  # Mock eslint_d so the sourced __lib helper runs but doesn't invoke real tools
  eslint_d() {
    echo "eslint_d $*" >> "$BATS_TMP_DIR/calls"
    return 0
  }
  # Prevent config resolution from traversing the real filesystem
  yarn-root() {
    return 1
  }
  bats_mock eslint_d yarn-root
}

@test "modifies file in-place by default" {
  local file="$BATS_TMP_DIR/test.yml"
  echo 'key: value' > "$file"

  bats_run_zsh "yml-fix $file"
  [[ "$status" -eq 0 ]]
  # No stdout output in in-place mode
  [[ "$output" == "" ]]
  # eslint_d called once, with --fix on the file
  local calls="$(cat "$BATS_TMP_DIR/calls")"
  [[ "$(echo "$calls" | wc -l)" -eq 1 ]]
  [[ "$calls" == *"--fix"* ]]
  [[ "$calls" == *"$file"* ]]
}

@test "--stdout prints fixed content without modifying original" {
  local file="$BATS_TMP_DIR/test.yml"
  echo 'key: value' > "$file"

  bats_run_zsh "yml-fix --stdout $file"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "key: value" ]]
  # Original file should be unchanged
  [[ "$(cat "$file")" == 'key: value' ]]
  # eslint_d must not have touched the original
  [[ "$(cat "$BATS_TMP_DIR/calls")" != *"$file"* ]]
}

@test "--original-path is forwarded to eslint-fix" {
  local file="$BATS_TMP_DIR/test.yml"
  local realPath="$BATS_TMP_DIR/real/path.yml"
  mkdir -p "${realPath:h}"
  echo 'key: value' > "$file"

  bats_run_zsh "yml-fix --stdout --original-path $realPath $file"
  [[ "$status" -eq 0 ]]
  local calls="$(cat "$BATS_TMP_DIR/calls")"
  [[ "$calls" == *"--stdin-filename $realPath"* ]]
}

@test "--stdout with multiple files exits 1" {
  local file1="$BATS_TMP_DIR/a.yml"
  local file2="$BATS_TMP_DIR/b.yml"
  echo 'a: 1' > "$file1"
  echo 'b: 2' > "$file2"

  bats_run_zsh "yml-fix --stdout $file1 $file2"
  [[ "$status" -eq 1 ]]
}

@test "--stdout with a directory exits 1" {
  local dir="$BATS_TMP_DIR/src"
  mkdir -p "$dir"
  echo 'a: 1' > "$dir/a.yml"

  bats_run_zsh "yml-fix --stdout $dir"
  [[ "$status" -eq 1 ]]
}

@test "--original-path with multiple files exits 1" {
  local file1="$BATS_TMP_DIR/a.yml"
  local file2="$BATS_TMP_DIR/b.yml"
  echo 'a: 1' > "$file1"
  echo 'b: 2' > "$file2"

  bats_run_zsh "yml-fix --original-path /some/path.yml $file1 $file2"
  [[ "$status" -eq 1 ]]
}

@test "--original-path with a directory exits 1" {
  local dir="$BATS_TMP_DIR/src"
  mkdir -p "$dir"
  echo 'a: 1' > "$dir/a.yml"

  bats_run_zsh "yml-fix --original-path /some/path.yml $dir"
  [[ "$status" -eq 1 ]]
}

@test "expands directories and fixes all .yml files inside" {
  local dir="$BATS_TMP_DIR/src"
  mkdir -p "$dir"
  echo 'a: 1' > "$dir/a.yml"
  echo 'b: 2' > "$dir/b.yml"
  # Non-yml files should be skipped by file-expand --filter is-yml
  echo 'hello' > "$dir/readme.txt"
  echo 'c: 3' > "$dir/c.yaml"

  bats_run_zsh "yml-fix $dir"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "" ]]

  local calls="$(cat "$BATS_TMP_DIR/calls")"
  [[ "$(echo "$calls" | wc -l)" -eq 1 ]]
  [[ "$calls" == *"a.yml"* ]]
  [[ "$calls" == *"b.yml"* ]]
  [[ "$calls" != *"readme.txt"* ]]
  [[ "$calls" != *"c.yaml"* ]]
}

@test "ignores a .yaml file" {
  local file="$BATS_TMP_DIR/test.yaml"
  echo 'key: value' > "$file"

  bats_run_zsh "yml-fix $file"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "" ]]
  [[ ! -e "$BATS_TMP_DIR/calls" ]]
}

@test "runs nothing when the path does not exist" {
  bats_run_zsh "yml-fix $BATS_TMP_DIR/missing.yml"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "" ]]
  [[ ! -e "$BATS_TMP_DIR/calls" ]]
}
