bats_load_library 'helper'

## Mock underlying binaries so the sourced __lib helpers run but don't invoke real tools
## Tests control eslint output by writing to $BATS_TMP_DIR/eslint_json_output
setup() {
  bats_tmp_dir

  # Default clean eslint output (raw eslint format)
  printf '%s' '[{"filePath":"clean.yml","messages":[],"errorCount":0,"warningCount":0}]' > "$BATS_TMP_DIR/eslint_json_output"

  # Prevent config resolution from traversing the real filesystem
  yarn-root() { return 1; }
  # Record yml-fix calls for --fix tests
  yml-fix() { printf '%s\n' "$*" >> "$BATS_TMP_DIR/fix_calls"; }
  # eslint_d returns its raw JSON output, and records its calls
  eslint_d() {
    printf '%s\n' "$*" >> "$BATS_TMP_DIR/eslint_calls"
    cat "$BATS_TMP_DIR/eslint_json_output"
  }
  bats_mock yarn-root yml-fix eslint_d
}

# --- Stylish output (default) ---

@test "clean file: no output, exits 0" {
  local file="$BATS_TMP_DIR/clean.yml"
  echo 'key: value' > "$file"

  printf '%s' '[{"filePath":"'"$file"'","messages":[],"errorCount":0,"warningCount":0}]' > "$BATS_TMP_DIR/eslint_json_output"

  bats_run_zsh "yml-lint $file"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "" ]]
}

@test "file with violations: grouped stylish output, exits 1" {
  local file="$BATS_TMP_DIR/bad.yml"
  echo 'key:   value' > "$file"

  printf '%s' '[{"filePath":"'"$file"'","messages":[{"ruleId":"yml/key-spacing","severity":2,"message":"Extra space after colon","line":1,"column":5}],"errorCount":1,"warningCount":0}]' > "$BATS_TMP_DIR/eslint_json_output"

  bats_run_zsh "yml-lint $file"
  [[ "$status" -eq 1 ]]
  [[ "$output" == *"bad.yml"* ]]
  [[ "$output" == *"1:5"* ]]
  [[ "$output" == *"error"* ]]
  [[ "$output" == *"Extra space after colon"* ]]
  [[ "$output" == *"yml/key-spacing"* ]]
}

@test "stylish output outside a git repo: paths relative to current directory" {
  local file="$BATS_TMP_DIR/bad.yml"
  echo 'key:   value' > "$file"

  printf '%s' '[{"filePath":"'"$file"'","messages":[{"ruleId":"yml/key-spacing","severity":2,"message":"Extra space after colon","line":1,"column":5}],"errorCount":1,"warningCount":0}]' > "$BATS_TMP_DIR/eslint_json_output"

  bats_run_zsh "cd $BATS_TMP_DIR && yml-lint bad.yml"
  [[ "$status" -eq 1 ]]
  [[ "${#lines[@]}" -eq 2 ]]
  [[ "${lines[0]}" == "bad.yml" ]]
  [[ "${lines[1]}" == "  1:5  error  Extra space after colon  yml/key-spacing" ]]
}

@test "multiple files: all linted in one call, violations grouped by file" {
  local file1="$BATS_TMP_DIR/a.yml"
  local file2="$BATS_TMP_DIR/b.yml"
  echo 'key: 1' > "$file1"
  echo 'key: 2' > "$file2"

  printf '%s' '[{"filePath":"'"$file1"'","messages":[{"ruleId":"yml/rule-a","severity":2,"message":"error in a","line":1,"column":1}],"errorCount":1,"warningCount":0},{"filePath":"'"$file2"'","messages":[{"ruleId":"yml/rule-b","severity":1,"message":"error in b","line":2,"column":3}],"errorCount":0,"warningCount":1}]' > "$BATS_TMP_DIR/eslint_json_output"

  bats_run_zsh "yml-lint $file1 $file2"
  [[ "$status" -eq 1 ]]
  [[ "$output" == *"a.yml"* ]]
  [[ "$output" == *"b.yml"* ]]
  # Blank line separates file groups
  local lineCount="$(printf '%s\n' "$output" | wc -l)"
  [[ "$lineCount" -ge 5 ]]
  # eslint_d ran once, with both files
  [[ "$(wc -l < "$BATS_TMP_DIR/eslint_calls")" -eq 1 ]]
  local calls="$(cat "$BATS_TMP_DIR/eslint_calls")"
  [[ "$calls" == *"a.yml"* ]]
  [[ "$calls" == *"b.yml"* ]]
}

# --- JSON output (--json) ---

@test "--json on clean file: outputs [], exits 0" {
  local file="$BATS_TMP_DIR/clean.yml"
  echo 'key: value' > "$file"

  printf '%s' '[{"filePath":"'"$file"'","messages":[],"errorCount":0,"warningCount":0}]' > "$BATS_TMP_DIR/eslint_json_output"

  bats_run_zsh "yml-lint --json $file"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "[]" ]]
}

@test "--json on file with violations: array of unified objects, exits 1" {
  local file="$BATS_TMP_DIR/bad.yml"
  echo 'key:   value' > "$file"

  printf '%s' '[{"filePath":"'"$file"'","messages":[{"ruleId":"yml/key-spacing","severity":2,"message":"Extra space after colon","line":1,"column":5}],"errorCount":1,"warningCount":0}]' > "$BATS_TMP_DIR/eslint_json_output"

  bats_run_zsh "yml-lint --json $file"
  [[ "$status" -eq 1 ]]
  local item="$(printf '%s' "$output" | jq '.[0]')"
  [[ "$(printf '%s' "$item" | jq -r '.file')" == "$file" ]]
  [[ "$(printf '%s' "$item" | jq -r '.code')" == "yml/key-spacing" ]]
  [[ "$(printf '%s' "$item" | jq -r '.level')" == "error" ]]
  [[ "$(printf '%s' "$item" | jq -r '.line')" == "1" ]]
  [[ "$(printf '%s' "$item" | jq -r '.column')" == "5" ]]
  [[ "$(printf '%s' "$item" | jq -r '.endLine')" == "1" ]]
  [[ "$(printf '%s' "$item" | jq -r '.endColumn')" == "5" ]]
  [[ "$(printf '%s' "$item" | jq -r '.message')" == "Extra space after colon" ]]
}

@test "--json with no YAML file: outputs [], exits 0, eslint is not run" {
  local file="$BATS_TMP_DIR/readme.txt"
  echo 'hello' > "$file"

  bats_run_zsh "yml-lint --json $file"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "[]" ]]
  [[ ! -f "$BATS_TMP_DIR/eslint_calls" ]]
}

# --- Fix mode ---

@test "--fix calls yml-fix first then reports remaining violations" {
  local file="$BATS_TMP_DIR/bad.yml"
  echo 'key:   value' > "$file"

  # yml-fix reduces violations: eslint returns 2 initially, 1 after fix
  yml-fix() {
    printf '%s\n' "$*" >> "$BATS_TMP_DIR/fix_calls"
    printf '%s' '[{"filePath":"'"$file"'","messages":[{"ruleId":"yml/unfixable","severity":2,"message":"Remaining issue","line":1,"column":1}],"errorCount":1,"warningCount":0}]' > "$BATS_TMP_DIR/eslint_json_output"
  }
  bats_mock yml-fix

  # Before fix: two violations
  printf '%s' '[{"filePath":"'"$file"'","messages":[{"ruleId":"yml/fixable","severity":2,"message":"Fixable issue","line":1,"column":1},{"ruleId":"yml/unfixable","severity":2,"message":"Remaining issue","line":1,"column":1}],"errorCount":2,"warningCount":0}]' > "$BATS_TMP_DIR/eslint_json_output"

  bats_run_zsh "yml-lint --fix --json $file"
  [[ "$status" -eq 1 ]]
  # yml-fix was called
  [[ -f "$BATS_TMP_DIR/fix_calls" ]]
  [[ "$(cat "$BATS_TMP_DIR/fix_calls")" == *"$file"* ]]
  # Only 1 remaining violation (reduced from 2)
  [[ "$(printf '%s' "$output" | jq 'length')" == "1" ]]
  [[ "$(printf '%s' "$output" | jq -r '.[0].message')" == "Remaining issue" ]]
}

@test "without --fix: yml-fix is not called" {
  local file="$BATS_TMP_DIR/clean.yml"
  echo 'key: value' > "$file"

  bats_run_zsh "yml-lint $file"
  [[ ! -f "$BATS_TMP_DIR/fix_calls" ]]
}

# --- Argument handling ---

@test "directory argument expands to .yml files only" {
  local dir="$BATS_TMP_DIR/src"
  mkdir -p "$dir"
  echo 'a: 1' > "$dir/a.yml"
  echo 'b: 2' > "$dir/b.yml"
  echo 'hello' > "$dir/readme.txt"
  echo 'c: 3' > "$dir/c.yaml"

  bats_run_zsh "yml-lint $dir"
  [[ "$status" -eq 0 ]]
  [[ -f "$BATS_TMP_DIR/eslint_calls" ]]
  local calls="$(cat "$BATS_TMP_DIR/eslint_calls")"
  [[ "$calls" == *"a.yml"* ]]
  [[ "$calls" == *"b.yml"* ]]
  [[ "$calls" != *"readme.txt"* ]]
  [[ "$calls" != *"c.yaml"* ]]
}

@test "no files provided: errors with exit 1" {
  bats_run_zsh "yml-lint 2>&1"
  [[ "$status" -eq 1 ]]
  [[ "$output" == *"No files provided"* ]]
}

# --- Internal errors ---

@test "eslint crashes: writes to stderr, nothing to stdout, exits 1" {
  local file="$BATS_TMP_DIR/dirty.yml"
  echo 'key: value' > "$file"

  eslint_d() {
    echo "eslint exploded" >&2
    return 2
  }
  bats_mock eslint_d

  bats_run_zsh "yml-lint $file 2>&1 >/dev/null"
  [[ "$status" -eq 1 ]]
  [[ "$output" == *"eslint"* ]]

  bats_run_zsh "yml-lint $file 2>/dev/null"
  [[ "$status" -eq 1 ]]
  [[ "$output" == "" ]]
}
