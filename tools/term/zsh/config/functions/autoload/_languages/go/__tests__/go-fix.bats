bats_load_library 'helper'

setup() {
  bats_tmp_dir

  # Mock goimports: record call, pass through in stdout mode
  goimports() {
    echo "goimports $*" >> "$BATS_TMP_DIR/calls"
    local hasW=0
    for arg in "$@"; do [[ "$arg" == "-w" ]] && hasW=1; done
    [[ $hasW -eq 0 ]] && cat
    return 0
  }
  # Mock gofumpt: record call, pass through in stdout mode
  gofumpt() {
    echo "gofumpt $*" >> "$BATS_TMP_DIR/calls"
    local hasW=0
    for arg in "$@"; do [[ "$arg" == "-w" ]] && hasW=1; done
    [[ $hasW -eq 0 ]] && cat
    return 0
  }
  bats_mock goimports gofumpt
}

@test "in-place by default for a single file" {
  local file="$BATS_TMP_DIR/main.go"
  printf 'package main\n' > "$file"

  bats_run_zsh "go-fix $file"
  [[ "$status" -eq 0 ]]
  # No stdout output in in-place mode
  [[ "$output" == "" ]]
  # Both tools called with -w flag
  local calls="$(cat "$BATS_TMP_DIR/calls")"
  [[ "$calls" == *"goimports -w $file"* ]]
  [[ "$calls" == *"gofumpt -w $file"* ]]
}

@test "in-place with multiple files" {
  local file1="$BATS_TMP_DIR/a.go"
  local file2="$BATS_TMP_DIR/b.go"
  printf 'package main\n' > "$file1"
  printf 'package main\n' > "$file2"

  bats_run_zsh "go-fix $file1 $file2"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "" ]]

  local calls="$(cat "$BATS_TMP_DIR/calls")"
  [[ "$calls" == *"goimports -w $file1 $file2"* ]]
  [[ "$calls" == *"gofumpt -w $file1 $file2"* ]]
}

@test "directory expansion in in-place mode" {
  local dir="$BATS_TMP_DIR/pkg"
  mkdir -p "$dir"
  local file1="$dir/a.go"
  local file2="$dir/b.go"
  printf 'package pkg\n' > "$file1"
  printf 'package pkg\n' > "$file2"

  bats_run_zsh "go-fix $dir"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "" ]]

  local calls="$(cat "$BATS_TMP_DIR/calls")"
  [[ "$calls" == *"goimports -w"* ]]
  [[ "$calls" == *"gofumpt -w"* ]]
}

@test "--stdout prints fixed code for single file" {
  local file="$BATS_TMP_DIR/main.go"
  printf 'package main\n' > "$file"

  bats_run_zsh "go-fix --stdout $file"
  [[ "$status" -eq 0 ]]
  # Should produce output on stdout
  [[ "$output" != "" ]]
  # Tools called with -w on a temp copy, not the original
  local calls="$(cat "$BATS_TMP_DIR/calls")"
  [[ "$calls" == *"goimports -w"* ]]
  [[ "$calls" != *"goimports -w $file"* ]]
}

@test "--stdout removes temp copy when goimports fails" {
  local file="$BATS_TMP_DIR/main.go"
  printf 'package main\n' > "$file"
  mktemp() { echo "$BATS_TMP_DIR/temporary-copy"; }
  goimports() { return 1; }
  bats_mock mktemp goimports

  bats_run_zsh "go-fix --stdout $file"
  [[ "$status" -eq 1 ]]
  [[ ! -f "$BATS_TMP_DIR/temporary-copy" ]]
}

@test "--stdout removes temp copy when gofumpt fails" {
  local file="$BATS_TMP_DIR/main.go"
  printf 'package main\n' > "$file"
  mktemp() { echo "$BATS_TMP_DIR/temporary-copy"; }
  gofumpt() { return 1; }
  bats_mock mktemp gofumpt

  bats_run_zsh "go-fix --stdout $file"
  [[ "$status" -eq 1 ]]
  [[ ! -f "$BATS_TMP_DIR/temporary-copy" ]]
}

@test "--stdout errors with multiple files" {
  local file1="$BATS_TMP_DIR/a.go"
  local file2="$BATS_TMP_DIR/b.go"
  printf 'package main\n' > "$file1"
  printf 'package main\n' > "$file2"

  bats_run_zsh "go-fix --stdout $file1 $file2"
  [[ "$status" -ne 0 ]]
}

@test "--original-path passes srcdir to goimports" {
  local file="$BATS_TMP_DIR/main.go"
  printf 'package main\n' > "$file"
  local originalPath="/home/user/project/cmd/main.go"

  bats_run_zsh "go-fix --original-path $originalPath $file"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "" ]]

  local calls="$(cat "$BATS_TMP_DIR/calls")"
  # goimports gets -srcdir with the directory of the original path
  [[ "$calls" == *"goimports -w -srcdir /home/user/project/cmd $file"* ]]
  # gofumpt is unaffected
  [[ "$calls" == *"gofumpt -w $file"* ]]
}

@test "--original-path errors with multiple files" {
  local file1="$BATS_TMP_DIR/a.go"
  local file2="$BATS_TMP_DIR/b.go"
  printf 'package main\n' > "$file1"
  printf 'package main\n' > "$file2"

  bats_run_zsh "go-fix --original-path /some/path $file1 $file2"
  [[ "$status" -ne 0 ]]
}

@test "--original-path combined with --stdout" {
  local file="$BATS_TMP_DIR/main.go"
  printf 'package main\n' > "$file"
  local originalPath="/home/user/project/cmd/main.go"

  bats_run_zsh "go-fix --stdout --original-path $originalPath $file"
  [[ "$status" -eq 0 ]]
  [[ "$output" != "" ]]

  local calls="$(cat "$BATS_TMP_DIR/calls")"
  # goimports gets -srcdir even in stdout mode
  [[ "$calls" == *"goimports -w -srcdir /home/user/project/cmd"* ]]
  # but NOT called on the original file (uses temp copy)
  [[ "$calls" != *"goimports -w -srcdir /home/user/project/cmd $file"* ]]
}

@test "goimports runs before gofumpt in in-place mode" {
  local file="$BATS_TMP_DIR/main.go"
  printf 'package main\n' > "$file"

  bats_run_zsh "go-fix $file"
  [[ "$status" -eq 0 ]]

  # goimports must appear on line 1, gofumpt on line 2
  local firstCall="$(sed -n '1p' "$BATS_TMP_DIR/calls")"
  local secondCall="$(sed -n '2p' "$BATS_TMP_DIR/calls")"
  [[ "$firstCall" == goimports* ]]
  [[ "$secondCall" == gofumpt* ]]
}

@test "runs nothing when the path does not exist" {
  bats_run_zsh "go-fix $BATS_TMP_DIR/missing.go"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "" ]]
  [[ ! -e "$BATS_TMP_DIR/calls" ]]
}
