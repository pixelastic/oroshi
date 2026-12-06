bats_load_library 'helper'

setup() {
  bats_tmp_dir
}

@test "exits 0 for a .yml file" {
  local file="$BATS_TMP_DIR/foo.yml"
  echo 'key: value' > "$file"
  bats_run_zsh "is-yml $file"
  [[ "$status" -eq 0 ]]
}

@test "exits 1 for a .yaml file" {
  local file="$BATS_TMP_DIR/foo.yaml"
  echo 'key: value' > "$file"
  bats_run_zsh "is-yml $file"
  [[ "$status" -eq 1 ]]
}

@test "exits 1 for a .json file" {
  local file="$BATS_TMP_DIR/foo.json"
  echo '{}' > "$file"
  bats_run_zsh "is-yml $file"
  [[ "$status" -eq 1 ]]
}

@test "exits 1 for a missing file" {
  bats_run_zsh "is-yml $BATS_TMP_DIR/nonexistent.yml"
  [[ "$status" -eq 1 ]]
}

@test "exits 1 for a directory" {
  local dir="$BATS_TMP_DIR/foo.yml"
  mkdir -p "$dir"
  bats_run_zsh "is-yml $dir"
  [[ "$status" -eq 1 ]]
}
