bats_load_library 'helper'

setup() {
  bats_tmp_dir

  # Record the lua-test call, one argument per line
  lua-test() { printf '%s\n' "$@" > "$BATS_TMP_DIR/calls.txt"; }
  bats_mock lua-test
}

@test "calls lua-test --token-saving with its arguments" {
  bats_run_zsh "lua-test-token-saving a_spec.lua b_spec.lua"
  [[ "$status" -eq 0 ]]
  [[ "$(cat "$BATS_TMP_DIR/calls.txt")" = $'--token-saving\na_spec.lua\nb_spec.lua' ]]
}

@test "calls lua-test unchanged when OROSHI_DISABLE_TOKEN_SAVING=1" {
  bats_run_zsh "OROSHI_DISABLE_TOKEN_SAVING=1 lua-test-token-saving a_spec.lua b_spec.lua"
  [[ "$status" -eq 0 ]]
  [[ "$(cat "$BATS_TMP_DIR/calls.txt")" = $'a_spec.lua\nb_spec.lua' ]]
}

@test "preserves the exit code of lua-test" {
  lua-test() { return 3; }
  bats_mock lua-test

  bats_run_zsh "lua-test-token-saving a_spec.lua"
  [[ "$status" -eq 3 ]]
}
