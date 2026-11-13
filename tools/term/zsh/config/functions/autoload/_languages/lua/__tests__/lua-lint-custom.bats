bats_load_library 'helper'

setup() {
  bats_tmp_dir
}

@test "outputs an empty array and exits 0 for a clean file" {
  local file="$BATS_TMP_DIR/clean.lua"
  printf '%s\n' '-- clean' >"$file"
  bats_run_zsh "lua-lint-custom '$file'"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "[]" ]]
}

@test "outputs unified JSON for a vim.deepcopy( call" {
  local file="$BATS_TMP_DIR/bad.lua"
  printf '%s\n' 'local x = vim.deepcopy(t)' >"$file"
  bats_run_zsh "lua-lint-custom '$file'"
  [[ "$(jq --raw-output '.[0].file' <<<"$output")" == "$file" ]]
  [[ "$(jq --raw-output '.[0].code' <<<"$output")" == "noVimDeepcopy" ]]
  [[ "$(jq --raw-output '.[0].level' <<<"$output")" == "error" ]]
  [[ "$(jq --raw-output '.[0].message' <<<"$output")" == *"F.clone"* ]]
}

@test "violation contains the correct line number" {
  local file="$BATS_TMP_DIR/bad.lua"
  printf '%s\n' '-- comment' 'local x = vim.deepcopy(t)' >"$file"
  bats_run_zsh "lua-lint-custom '$file'"
  [[ "$(jq --raw-output '.[0].line' <<<"$output")" == "2" ]]
}

@test "exits 1 when violation found" {
  local file="$BATS_TMP_DIR/bad.lua"
  printf '%s\n' 'local x = vim.deepcopy(t)' >"$file"
  bats_run_zsh "lua-lint-custom '$file'"
  [[ "$status" -eq 1 ]]
}

@test "reports an absolute file path for a relative input" {
  printf '%s\n' 'local x = vim.deepcopy(t)' >"$BATS_TMP_DIR/bad.lua"
  bats_run_zsh "cd '$BATS_TMP_DIR' && lua-lint-custom bad.lua"
  [[ "$(jq --raw-output '.[0].file' <<<"$output")" == "$BATS_TMP_DIR/bad.lua" ]]
}
