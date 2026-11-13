bats_load_library 'helper'

setup() {
  bats_tmp_dir
}

@test "outputs an empty array and exits 0 for a clean file" {
  local file="$BATS_TMP_DIR/clean.lua"
  printf '%s\n' '-- clean' >"$file"
  bats_run_zsh "lua-lint-selene '$file'"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "[]" ]]
}

@test "outputs unified JSON with 1-based positions for a violation" {
  local file="$BATS_TMP_DIR/bad.lua"
  printf 'undefined_func()\n' >"$file"
  bats_run_zsh "lua-lint-selene '$file'"
  [[ "$(jq --raw-output '.[0].file' <<<"$output")" == "$file" ]]
  [[ "$(jq --raw-output '.[0].code' <<<"$output")" == "undefined_variable" ]]
  [[ "$(jq --raw-output '.[0].level' <<<"$output")" == "error" ]]
  [[ "$(jq --raw-output '.[0].line' <<<"$output")" == "1" ]]
  [[ "$(jq --raw-output '.[0].endLine' <<<"$output")" == "1" ]]
  [[ "$(jq --raw-output '.[0].column' <<<"$output")" == "1" ]]
  [[ "$(jq --raw-output '.[0].endColumn' <<<"$output")" == "15" ]]
  [[ "$(jq --raw-output '.[0].message' <<<"$output")" == *"undefined_func"* ]]
}

@test "maps the selene Warning severity to warn" {
  local file="$BATS_TMP_DIR/warn.lua"
  printf 'local x = 1\n' >"$file"
  bats_run_zsh "lua-lint-selene '$file'"
  [[ "$(jq --raw-output '.[0].code' <<<"$output")" == "unused_variable" ]]
  [[ "$(jq --raw-output '.[0].level' <<<"$output")" == "warn" ]]
}

@test "reports an absolute file path for a relative input" {
  printf 'undefined_func()\n' >"$BATS_TMP_DIR/bad.lua"
  bats_run_zsh "cd '$BATS_TMP_DIR' && lua-lint-selene bad.lua"
  [[ "$(jq --raw-output '.[0].file' <<<"$output")" == "$BATS_TMP_DIR/bad.lua" ]]
}

@test "merges the violations of several files" {
  printf 'foo()\n' >"$BATS_TMP_DIR/a.lua"
  printf 'bar()\n' >"$BATS_TMP_DIR/b.lua"
  bats_run_zsh "lua-lint-selene '$BATS_TMP_DIR/a.lua' '$BATS_TMP_DIR/b.lua'"
  [[ "$(jq 'length' <<<"$output")" -eq 2 ]]
}

@test "exits 1 when violation found" {
  local file="$BATS_TMP_DIR/bad.lua"
  printf 'undefined_func()\n' >"$file"
  bats_run_zsh "lua-lint-selene '$file'"
  [[ "$status" -eq 1 ]]
}

@test "exits 1 with an error on stderr when selene fails" {
  bats_run_zsh "lua-lint-selene '$BATS_TMP_DIR/missing.lua'"
  [[ "$status" -eq 1 ]]
  [[ "$output" == *"selene failed"* ]]
  [[ "$output" != *"[]"* ]]
}

@test "reports parse errors as violations" {
  local file="$BATS_TMP_DIR/broken.lua"
  printf 'local = =\n' >"$file"
  bats_run_zsh "lua-lint-selene '$file'"
  [[ "$status" -eq 1 ]]
  [[ "$(jq --raw-output '.[0].code' <<<"$output")" == "parse_error" ]]
}
