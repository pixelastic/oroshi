bats_load_library 'helper'

setup() {
  bats_tmp_dir
}

# Mock the project-local stylelint binary, its behavior comes from stdin
mock_stylelint() {
  mkdir -p "$BATS_TMP_DIR/node_modules/.bin"
  cat > "$BATS_TMP_DIR/node_modules/.bin/stylelint"
  chmod +x "$BATS_TMP_DIR/node_modules/.bin/stylelint"
  yarn-root() { echo "$BATS_TMP_DIR"; }
  bats_mock yarn-root
  bats_disable_worktree_aware
}

@test "clean file: no output, exits 0" {
  local file="$BATS_TMP_DIR/clean.css"
  printf 'a { color: red; }\n' > "$file"

  mock_stylelint <<SCRIPT
#!/bin/bash
printf '[{"source":"$file","warnings":[]}]\n'
exit 0
SCRIPT

  bats_run_zsh "css-lint $file"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "" ]]
}

@test "--json: clean file outputs empty array, exits 0" {
  local file="$BATS_TMP_DIR/clean.css"
  printf 'a { color: red; }\n' > "$file"

  mock_stylelint <<SCRIPT
#!/bin/bash
printf '[{"source":"$file","warnings":[]}]\n'
exit 0
SCRIPT

  bats_run_zsh "css-lint --json $file"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "[]" ]]
}

@test "--json: dirty file outputs the unified schema" {
  local file="$BATS_TMP_DIR/dirty.css"
  printf 'a { color: RED; }\n' > "$file"

  mock_stylelint <<SCRIPT
#!/bin/bash
printf '[{"source":"$file","warnings":[{"line":1,"column":12,"endLine":1,"endColumn":15,"rule":"value-keyword-case","severity":"error","text":"Expected \\\\"RED\\\\" to be \\\\"red\\\\""}]}]\n'
exit 2
SCRIPT

  bats_run_zsh "css-lint --json $file"
  [[ "$status" -eq 1 ]]
  local item="$(printf '%s' "$output" | jq '.[0]')"
  [[ "$(printf '%s' "$item" | jq -r '.file')" == "$file" ]]
  [[ "$(printf '%s' "$item" | jq -r '.code')" == "value-keyword-case" ]]
  [[ "$(printf '%s' "$item" | jq -r '.level')" == "error" ]]
  [[ "$(printf '%s' "$item" | jq -r '.line')" == "1" ]]
  [[ "$(printf '%s' "$item" | jq -r '.column')" == "12" ]]
  [[ "$(printf '%s' "$item" | jq -r '.message')" == 'Expected "RED" to be "red"' ]]
  [[ "$(printf '%s' "$item" | jq 'keys | length')" == "8" ]]
}

@test "--json: maps stylelint severity to error or warn" {
  local file="$BATS_TMP_DIR/dirty.css"
  printf 'a { color: RED; }\n' > "$file"

  mock_stylelint <<SCRIPT
#!/bin/bash
printf '[{"source":"$file","warnings":[{"line":1,"column":1,"endLine":1,"endColumn":2,"rule":"a","severity":"error","text":"first"},{"line":2,"column":1,"endLine":2,"endColumn":2,"rule":"b","severity":"warning","text":"second"}]}]\n'
exit 2
SCRIPT

  bats_run_zsh "css-lint --json $file"
  [[ "$(printf '%s' "$output" | jq -r '.[0].level')" == "error" ]]
  [[ "$(printf '%s' "$output" | jq -r '.[1].level')" == "warn" ]]
}

@test "--json: keeps endLine and endColumn from stylelint" {
  local file="$BATS_TMP_DIR/dirty.css"
  printf 'a { color: RED; }\n' > "$file"

  mock_stylelint <<SCRIPT
#!/bin/bash
printf '[{"source":"$file","warnings":[{"line":3,"column":4,"endLine":5,"endColumn":6,"rule":"a","severity":"error","text":"multi-line"}]}]\n'
exit 2
SCRIPT

  bats_run_zsh "css-lint --json $file"
  [[ "$(printf '%s' "$output" | jq -r '.[0].endLine')" == "5" ]]
  [[ "$(printf '%s' "$output" | jq -r '.[0].endColumn')" == "6" ]]
}

@test "default: prints the stylish format and exits 1" {
  local file="$BATS_TMP_DIR/dirty.css"
  printf 'a { color: RED; }\n' > "$file"

  mock_stylelint <<SCRIPT
#!/bin/bash
printf '[{"source":"$file","warnings":[{"line":1,"column":12,"endLine":1,"endColumn":15,"rule":"value-keyword-case","severity":"warning","text":"Expected lowercase"}]}]\n'
exit 2
SCRIPT

  bats_run_zsh "css-lint $file"
  [[ "$status" -eq 1 ]]
  [[ "$output" == *"dirty.css"* ]]
  [[ "$output" == *"1:12"* ]]
  [[ "$output" == *"warn"* ]]
  [[ "$output" == *"Expected lowercase"* ]]
  [[ "$output" == *"value-keyword-case"* ]]
}

@test "reads the report that stylelint writes to stderr" {
  local file="$BATS_TMP_DIR/dirty.css"
  printf 'a { colr: red; }\n' > "$file"

  mock_stylelint <<SCRIPT
#!/bin/bash
printf '[{"source":"$file","warnings":[{"line":1,"column":5,"rule":"property-no-unknown","severity":"error","text":"Unknown property"}]}]\n' >&2
exit 2
SCRIPT

  bats_run_zsh "css-lint $file"
  [[ "$status" -eq 1 ]]
  [[ "$output" == *"Unknown property"* ]]
}
