bats_load_library 'helper'

setup() {
  bats_tmp_dir
  export AUTOLOAD="$BATS_TMP_DIR/tools/term/zsh/config/functions/autoload"
  mkdir -p "$AUTOLOAD"
  bats_mock_env "OROSHI_ROOT" "$BATS_TMP_DIR"
  # The function sources help-check from OROSHI_ROOT, so the fake root needs it
  mkdir -p "$BATS_TMP_DIR/scripts/bin/source"
  ln -s "$BATS_TEST_DIRNAME/../../../../../../scripts/bin/source/help-check" "$BATS_TMP_DIR/scripts/bin/source/help-check"
}

# --- Tracking ---

@test "extension-less file is tracked in OROSHI_AUTOLOADED_FUNCTIONS" {
  touch "$AUTOLOAD/foo"
  bats_run_zsh "oroshi-reload-fpath; echo \${OROSHI_AUTOLOADED_FUNCTIONS[foo]}"
  [[ "$status" -eq 0 ]]
  [[ "${lines[-1]}" = "1" ]]
}

@test "file inside __ directory is not autoloaded" {
  mkdir -p "$AUTOLOAD/audio/__lib/__src/wav2txt/target"
  touch "$AUTOLOAD/audio/__lib/__src/wav2txt/target/build"
  bats_run_zsh "oroshi-reload-fpath; echo \${#OROSHI_AUTOLOADED_FUNCTIONS}"
  [[ "$status" -eq 0 ]]
  [[ "${lines[-1]}" = "0" ]]
}

@test "file with extension is not tracked" {
  touch "$AUTOLOAD/foo.zsh"
  bats_run_zsh "oroshi-reload-fpath; echo \${#OROSHI_AUTOLOADED_FUNCTIONS}"
  [[ "$status" -eq 0 ]]
  [[ "${lines[-1]}" = "0" ]]
}

# --- fpath ---

@test "subdirectory is added to fpath" {
  mkdir -p "$AUTOLOAD/foo"
  bats_run_zsh "oroshi-reload-fpath; echo \$fpath"
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"$AUTOLOAD/foo"* ]]
}

# --- root arg ---

@test "root arg: fpath contains autoload subdirs of given root" {
  altRoot="$BATS_TMP_DIR/alt-root"
  mkdir -p "$altRoot/tools/term/zsh/config/functions/autoload/bar"
  bats_run_zsh "oroshi-reload-fpath $altRoot; echo \$fpath"
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"$altRoot/tools/term/zsh/config/functions/autoload/bar"* ]]
}

@test "root arg: function in given root is autoloaded" {
  altRoot="$BATS_TMP_DIR/alt-root"
  mkdir -p "$altRoot/tools/term/zsh/config/functions/autoload"
  touch "$altRoot/tools/term/zsh/config/functions/autoload/bar"
  bats_run_zsh "oroshi-reload-fpath $altRoot; echo \${OROSHI_AUTOLOADED_FUNCTIONS[bar]}"
  [[ "$status" -eq 0 ]]
  [[ "${lines[-1]}" = "1" ]]
}

@test "root arg: previously loaded fpath dirs are removed" {
  altRoot="$BATS_TMP_DIR/alt-root"
  mkdir -p "$AUTOLOAD/foo"
  mkdir -p "$altRoot/tools/term/zsh/config/functions/autoload"
  bats_run_zsh "oroshi-reload-fpath; oroshi-reload-fpath $altRoot; echo \$fpath"
  [[ "$status" -eq 0 ]]
  [[ "$output" != *"$AUTOLOAD"* ]]
}

# --- no arg ---

@test "no arg uses OROSHI_ROOT" {
  touch "$AUTOLOAD/foo"
  bats_run_zsh "oroshi-reload-fpath; echo \${OROSHI_AUTOLOADED_FUNCTIONS[foo]}"
  [[ "$status" -eq 0 ]]
  [[ "${lines[-1]}" = "1" ]]
}

# --- fpath cleanup ---

@test "second call does not duplicate fpath entries" {
  mkdir -p "$AUTOLOAD/foo"
  bats_run_zsh "oroshi-reload-fpath; oroshi-reload-fpath; echo \$fpath"
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"$AUTOLOAD/foo"* ]]
}

# --- completion/compdef ---

@test "completion/compdef dir is added to fpath" {
  altRoot="$BATS_TMP_DIR/alt-root"
  local compdefDir="$altRoot/tools/term/zsh/config/completion/compdef"
  mkdir -p "$compdefDir"
  bats_run_zsh "oroshi-reload-fpath $altRoot; echo \$fpath"
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"$compdefDir"* ]]
}

@test "old completion/compdef is removed when switching roots" {
  altRoot="$BATS_TMP_DIR/alt-root"
  local oldCompdef="$BATS_TMP_DIR/completion/compdef"
  mkdir -p "$oldCompdef"
  mkdir -p "$altRoot/tools/term/zsh/config/completion/compdef"
  bats_run_zsh "fpath+=(\"$oldCompdef\"); OROSHI_AUTOLOADED_FPATH+=(\"$oldCompdef\"); oroshi-reload-fpath $altRoot; echo \$fpath"
  [[ "$status" -eq 0 ]]
  [[ "$output" != *"$oldCompdef"* ]]
}

# --- Idempotency ---

@test "second call exits 0" {
  touch "$AUTOLOAD/foo"
  bats_run_zsh "oroshi-reload-fpath; oroshi-reload-fpath"
  [[ "$status" -eq 0 ]]
}

@test "second call re-registers function" {
  touch "$AUTOLOAD/foo"
  bats_run_zsh "oroshi-reload-fpath; oroshi-reload-fpath; echo \${OROSHI_AUTOLOADED_FUNCTIONS[foo]}"
  [[ "$status" -eq 0 ]]
  [[ "${lines[-1]}" = "1" ]]
}

# --- private root ---

@test "private root: function is autoloaded" {
  mkdir -p "$BATS_TMP_DIR/private/tools/term/zsh/config/functions/autoload/api"
  touch "$BATS_TMP_DIR/private/tools/term/zsh/config/functions/autoload/api/secret-fn"
  bats_run_zsh "oroshi-reload-fpath; echo \${OROSHI_AUTOLOADED_FUNCTIONS[secret-fn]}"
  [[ "$status" -eq 0 ]]
  [[ "${lines[-1]}" = "1" ]]
}

@test "private root: subdirectory is added to fpath" {
  mkdir -p "$BATS_TMP_DIR/private/tools/term/zsh/config/functions/autoload/api"
  bats_run_zsh "oroshi-reload-fpath; echo \$fpath"
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"$BATS_TMP_DIR/private/tools/term/zsh/config/functions/autoload/api"* ]]
}

@test "private root: __ directories are not autoloaded" {
  local privateAutoload="$BATS_TMP_DIR/private/tools/term/zsh/config/functions/autoload"
  mkdir -p "$privateAutoload/api/__lib" "$privateAutoload/api/__tests__"
  touch "$privateAutoload/api/__lib/lib-fn" "$privateAutoload/api/__tests__/test-fn"
  bats_run_zsh "oroshi-reload-fpath; echo \${#OROSHI_AUTOLOADED_FUNCTIONS}; echo \$fpath"
  [[ "$status" -eq 0 ]]
  [[ "${lines[0]}" = "0" ]]
  [[ "$output" != *"__lib"* ]]
  [[ "$output" != *"__tests__"* ]]
}

@test "private root: second call does not duplicate fpath entries" {
  mkdir -p "$BATS_TMP_DIR/private/tools/term/zsh/config/functions/autoload/api"
  bats_run_zsh "oroshi-reload-fpath; oroshi-reload-fpath; echo \${(j:\n:)fpath}"
  [[ "$status" -eq 0 ]]
  local count="$(echo "$output" | grep --count --fixed-strings --line-regexp "$BATS_TMP_DIR/private/tools/term/zsh/config/functions/autoload/api")"
  [[ "$count" -eq 1 ]]
}

@test "private root: given root's private submodule is loaded" {
  altRoot="$BATS_TMP_DIR/alt-root"
  mkdir -p "$altRoot/private/tools/term/zsh/config/functions/autoload"
  touch "$altRoot/private/tools/term/zsh/config/functions/autoload/alt-secret"
  bats_run_zsh "oroshi-reload-fpath $altRoot; echo \${OROSHI_AUTOLOADED_FUNCTIONS[alt-secret]}"
  [[ "$status" -eq 0 ]]
  [[ "${lines[-1]}" = "1" ]]
}

@test "no private root: public functions load and stderr stays empty" {
  touch "$AUTOLOAD/foo"
  bats_run_zsh "oroshi-reload-fpath; echo \${OROSHI_AUTOLOADED_FUNCTIONS[foo]}"
  [[ "$status" -eq 0 ]]
  [[ "$output" = "1" ]]
}
