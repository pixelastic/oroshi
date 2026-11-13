bats_load_library 'helper'

setup() {
  bats_tmp_dir
}

@test "reports a selene and a custom rule violation together" {
  local file="$BATS_TMP_DIR/bad.lua"
  printf '%s\n' 'undefined_func()' 'local x = vim.deepcopy({})' >"$file"
  bats_run_zsh "lua-lint --json '$file'"
  [[ "$status" -eq 1 ]]
  [[ "$(jq --raw-output 'map(.code) | index("undefined_variable") != null' <<<"$output")" == "true" ]]
  [[ "$(jq --raw-output 'map(.code) | index("noVimDeepcopy") != null' <<<"$output")" == "true" ]]
}

@test "--json outputs the unified schema" {
  local file="$BATS_TMP_DIR/bad.lua"
  printf '%s\n' 'local x = vim.deepcopy({})' 'return x' >"$file"
  bats_run_zsh "lua-lint --json '$file'"
  [[ "$(jq --compact-output '.[0] | keys' <<<"$output")" == '["code","column","endColumn","endLine","file","level","line","message"]' ]]
}

@test "--json outputs an empty array for a clean file" {
  local file="$BATS_TMP_DIR/clean.lua"
  printf '%s\n' '-- clean' >"$file"
  bats_run_zsh "lua-lint --json '$file'"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "[]" ]]
}

@test "default output is stylish, grouped by file" {
  local file="$BATS_TMP_DIR/bad.lua"
  printf '%s\n' 'local x = vim.deepcopy({})' 'return x' >"$file"
  bats_run_zsh "lua-lint '$file'"
  [[ "$status" -eq 1 ]]
  [[ "${lines[0]}" == *"bad.lua" ]]
  [[ "${lines[1]}" == "  1:1  error  Use F.clone instead of vim.deepcopy  noVimDeepcopy" ]]
  [[ "$output" != *'"code"'* ]]
}

@test "exits 0 with no output for a clean file" {
  local file="$BATS_TMP_DIR/clean.lua"
  printf '%s\n' '-- clean' >"$file"
  bats_run_zsh "lua-lint '$file'"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "" ]]
}

@test "exits 1 without arguments" {
  bats_run_zsh "lua-lint"
  [[ "$status" -eq 1 ]]
}

@test "--fix formats a badly indented file, then reports what remains" {
  local file="$BATS_TMP_DIR/bad.lua"
  printf '%s\n' 'local function foo()' '        return vim.deepcopy({})' 'end' 'return foo' >"$file"
  bats_run_zsh "lua-lint --fix --json '$file'"
  [[ "$status" -eq 1 ]]
  [[ "$(sed -n 2p "$file")" == "  return vim.deepcopy({})" ]]
  [[ "$(jq --raw-output '.[0].code' <<<"$output")" == "noVimDeepcopy" ]]
}

@test "expands directories and skips non-Lua files" {
  local dir="$BATS_TMP_DIR/pkg"
  mkdir -p "$dir"
  printf '%s\n' 'local x = vim.deepcopy({})' 'return x' >"$dir/a.lua"
  printf '%s\n' 'local x = vim.deepcopy({})' >"$dir/notes.txt"
  bats_run_zsh "lua-lint --json '$dir'"
  [[ "$status" -eq 1 ]]
  [[ "$(jq 'length' <<<"$output")" -eq 1 ]]
  [[ "$(jq --raw-output '.[0].file' <<<"$output")" == "$dir/a.lua" ]]
}

@test "--json outputs an empty array when no Lua file is given" {
  printf 'text\n' >"$BATS_TMP_DIR/notes.txt"
  bats_run_zsh "lua-lint --json '$BATS_TMP_DIR/notes.txt'"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "[]" ]]
}
