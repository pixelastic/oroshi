bats_load_library 'helper'

setup() {
  bats_tmp_dir
}

# Argument validation
@test "exits with error when called with no arguments" {
  bats_run_zsh "helper-list-raw"
  [[ "$status" -ne 0 ]]
}

# Output format
@test "outputs 3 fields separated by ▮" {
  bats_run_zsh "helper-list-raw slugify"
  [[ "$status" -eq 0 ]]
  local firstLine="${lines[0]}"
  local fieldCount="$(echo "$firstLine" | awk -F'▮' '{print NF}')"
  [[ "$fieldCount" -eq 3 ]]
}

@test "first field is the helper name" {
  bats_run_zsh "helper-list-raw slugify"
  [[ "$status" -eq 0 ]]
  local firstLine="${lines[0]}"
  local name="${firstLine%%▮*}"
  [[ "$name" == "slugify" ]]
}

@test "third field is an absolute filepath" {
  bats_run_zsh "helper-list-raw slugify"
  [[ "$status" -eq 0 ]]
  local firstLine="${lines[0]}"
  local filepath="$(echo "$firstLine" | awk -F'▮' '{print $3}')"
  [[ "$filepath" == /* ]]
}

# Filtering
@test "returns results for a known helper keyword" {
  bats_run_zsh "helper-list-raw slugify"
  [[ "$status" -eq 0 ]]
  [[ "$output" != "" ]]
}

@test "returns empty output for a nonsense keyword" {
  bats_run_zsh "helper-list-raw zzzzxxxxxnonexistent"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "" ]]
}

@test "matches regardless of keyword order" {
  bats_run_zsh "helper-list-raw sort filepaths"
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"sort-filepaths"* ]]
}

# JS file exclusion
@test "does not return .js files as helper names" {
  bats_run_zsh "helper-list-raw jsonc-remove-key"
  [[ "$status" -eq 0 ]]
  for line in "${lines[@]}"; do
    local name="${line%%▮*}"
    [[ "$name" != *".js" ]]
  done
}

# Private root
@test "lists a helper of the private root" {
  local privateAutoload="$BATS_TMP_DIR/private/tools/term/zsh/config/functions/autoload/api"
  ln --symbolic "$OROSHI_ROOT/tools" "$BATS_TMP_DIR/tools"
  ln --symbolic "$OROSHI_ROOT/scripts" "$BATS_TMP_DIR/scripts"
  mkdir -p "$privateAutoload"
  printf '# Private fixture\necho body\n' > "$privateAutoload/fixture-private-helper"
  bats_run_zsh "OROSHI_ROOT=$BATS_TMP_DIR; oroshi-reload-fpath; helper-list-raw fixture-private-helper"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "fixture-private-helper▮Private fixture▮$privateAutoload/fixture-private-helper" ]]
}

@test "ignores __ folders of the private root" {
  local privateAutoload="$BATS_TMP_DIR/private/tools/term/zsh/config/functions/autoload/api"
  ln --symbolic "$OROSHI_ROOT/tools" "$BATS_TMP_DIR/tools"
  ln --symbolic "$OROSHI_ROOT/scripts" "$BATS_TMP_DIR/scripts"
  mkdir -p "$privateAutoload/__lib"
  printf '# Hidden\n' > "$privateAutoload/__lib/fixture-hidden-helper"
  bats_run_zsh "OROSHI_ROOT=$BATS_TMP_DIR; helper-list-raw fixture-hidden-helper"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "" ]]
}

@test "lists public helpers when the private root is absent" {
  ln --symbolic "$OROSHI_ROOT/tools" "$BATS_TMP_DIR/tools"
  ln --symbolic "$OROSHI_ROOT/scripts" "$BATS_TMP_DIR/scripts"
  bats_run_zsh "OROSHI_ROOT=$BATS_TMP_DIR; helper-list-raw slugify"
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"slugify▮"* ]]
  [[ "$output" != *"/private/"* ]]
}
