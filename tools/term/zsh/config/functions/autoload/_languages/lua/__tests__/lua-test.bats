bats_load_library 'helper'

# Write a spec with one test, passing or failing
# Usage: write_spec <path> <name> <pass|fail>
write_spec() {
  local assertion="assert.is_true(true)"
  [[ "$3" == "fail" ]] && assertion="assert.is_true(false)"
  mkdir -p "$(dirname "$1")"
  printf 'describe("%s", function()\n  it("works", function()\n    %s\n  end)\nend)\n' "$2" "$assertion" > "$1"
}

setup() {
  # A project with a .busted file, two sources and their specs
  bats_tmp_dir
  echo 'return {}' > "$BATS_TMP_DIR/.busted"
  mkdir -p "$BATS_TMP_DIR/src"
  touch "$BATS_TMP_DIR/src/foo.lua" "$BATS_TMP_DIR/src/bar.lua"
  write_spec "$BATS_TMP_DIR/src/__tests__/foo_spec.lua" "foo spec" pass
  write_spec "$BATS_TMP_DIR/src/__tests__/bar_spec.lua" "bar spec" pass
}

@test "passing spec: exits 0" {
  bats_run_zsh "lua-test $BATS_TMP_DIR/src/__tests__/foo_spec.lua"
  [[ "$status" -eq 0 ]]
}

@test "failing spec: exits 1" {
  write_spec "$BATS_TMP_DIR/src/__tests__/foo_spec.lua" "foo spec" fail

  bats_run_zsh "lua-test $BATS_TMP_DIR/src/__tests__/foo_spec.lua"
  [[ "$status" -eq 1 ]]
}

@test "source file: runs its spec" {
  write_spec "$BATS_TMP_DIR/src/__tests__/foo_spec.lua" "foo spec" fail

  bats_run_zsh "lua-test $BATS_TMP_DIR/src/foo.lua"
  [[ "$status" -eq 1 ]]
  [[ "$output" == *"foo spec"* ]]
}

@test "source file: does not run the specs of other files" {
  write_spec "$BATS_TMP_DIR/src/__tests__/bar_spec.lua" "bar spec" fail

  bats_run_zsh "lua-test $BATS_TMP_DIR/src/foo.lua"
  [[ "$status" -eq 0 ]]
}

@test "directory: runs every spec below it" {
  write_spec "$BATS_TMP_DIR/src/__tests__/bar_spec.lua" "bar spec" fail

  bats_run_zsh "lua-test $BATS_TMP_DIR/src"
  [[ "$status" -eq 1 ]]
  [[ "$output" == *"bar spec"* ]]
}

@test "source and spec together: runs the spec once" {
  bats_run_zsh "lua-test $BATS_TMP_DIR/src/foo.lua $BATS_TMP_DIR/src/__tests__/foo_spec.lua"
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"1 success"* ]]
}

@test "specs of different projects: each runs with its own .busted" {
  mkdir -p "$BATS_TMP_DIR/other"
  echo 'return { default = { output = "TAP" } }' > "$BATS_TMP_DIR/other/.busted"
  write_spec "$BATS_TMP_DIR/other/__tests__/baz_spec.lua" "baz spec" pass

  bats_run_zsh "lua-test $BATS_TMP_DIR/src/__tests__/foo_spec.lua $BATS_TMP_DIR/other/__tests__/baz_spec.lua"
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"ok 1 - baz spec works"* ]]
}

@test "no argument: exits 0, prints nothing" {
  bats_run_zsh "lua-test"
  [[ "$status" -eq 0 ]]
  [[ "$output" = "" ]]
}

@test "source file without spec: exits 0, prints nothing" {
  touch "$BATS_TMP_DIR/src/baz.lua"

  bats_run_zsh "lua-test $BATS_TMP_DIR/src/baz.lua"
  [[ "$status" -eq 0 ]]
  [[ "$output" = "" ]]
}

@test "non-Lua file: skipped" {
  printf 'hello\n' > "$BATS_TMP_DIR/notes.txt"

  bats_run_zsh "lua-test $BATS_TMP_DIR/notes.txt"
  [[ "$status" -eq 0 ]]
  [[ "$output" = "" ]]
}

@test "spec can use F, O and O_require without setup" {
  # The real .busted file, its helper and the Neovim Lua modules
  local luaDir="$BATS_TMP_DIR/nvim-lua"
  cp --recursive "$OROSHI_ROOT/tools/vim/nvim/config/lua" "$luaDir"
  mkdir -p "$luaDir/oroshi/__tests__"
  cat > "$luaDir/oroshi/__tests__/globals_usage_spec.lua" <<'LUA'
describe("globals", function()
  it("are available", function()
    assert.is_table(F)
    assert.is_table(O)
    assert.is_function(O_require)
  end)
end)
LUA

  bats_run_zsh "lua-test $luaDir/oroshi/__tests__/globals_usage_spec.lua"
  [[ "$status" -eq 0 ]]
}

# ─── FAIL FAST ────────────────────────────────────────────────────────────────

@test "reports every failing spec without --fail-fast" {
  write_spec "$BATS_TMP_DIR/src/__tests__/bar_spec.lua" "bar spec" fail
  write_spec "$BATS_TMP_DIR/src/__tests__/foo_spec.lua" "foo spec" fail

  bats_run_zsh "lua-test $BATS_TMP_DIR/src"
  [[ "$status" -eq 1 ]]
  [[ "$output" == *"bar spec"* ]]
  [[ "$output" == *"foo spec"* ]]
}

@test "stops at the first failing spec with --fail-fast" {
  write_spec "$BATS_TMP_DIR/src/__tests__/bar_spec.lua" "bar spec" fail
  write_spec "$BATS_TMP_DIR/src/__tests__/foo_spec.lua" "foo spec" fail

  bats_run_zsh "lua-test --fail-fast $BATS_TMP_DIR/src"
  [[ "$status" -eq 1 ]]
  [[ "$output" == *"bar spec"* ]]
  [[ "$output" != *"foo spec"* ]]
}

@test "stops at the first failing project with --fail-fast" {
  mkdir -p "$BATS_TMP_DIR/other"
  echo 'return {}' > "$BATS_TMP_DIR/other/.busted"
  write_spec "$BATS_TMP_DIR/other/__tests__/baz_spec.lua" "baz spec" fail
  write_spec "$BATS_TMP_DIR/src/__tests__/foo_spec.lua" "foo spec" fail

  bats_run_zsh "lua-test --fail-fast $BATS_TMP_DIR/other/__tests__/baz_spec.lua $BATS_TMP_DIR/src/__tests__/foo_spec.lua"
  [[ "$status" -eq 1 ]]
  [[ "$output" == *"baz spec"* ]]
  [[ "$output" != *"foo spec"* ]]
}

# ─── TOKEN SAVING ─────────────────────────────────────────────────────────────

@test "--token-saving, all specs pass: prints only 'All tests passed.'" {
  bats_run_zsh "lua-test --token-saving $BATS_TMP_DIR/src"
  [[ "$status" -eq 0 ]]
  [[ "$output" = "All tests passed." ]]
}

@test "--token-saving, a spec fails: prints the failure, not the passing specs" {
  write_spec "$BATS_TMP_DIR/src/__tests__/bar_spec.lua" "bar spec" fail

  bats_run_zsh "lua-test --token-saving $BATS_TMP_DIR/src"
  [[ "$status" -eq 1 ]]
  [[ "$output" == *"bar spec works"* ]]
  [[ "$output" != *"foo spec"* ]]
  [[ "$output" != *"All tests passed."* ]]
}
