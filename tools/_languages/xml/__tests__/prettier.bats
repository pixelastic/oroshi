bats_load_library 'helper'

setup() {
  bats_tmp_dir
  XML_FILE="$BATS_TMP_DIR/file.xml"
  echo '<root    a="1"></root>' >"$XML_FILE"
}

# Another root dependency could ask for another prettier version, and its copy
# would then be the one hoisted at the root
@test "the prettier in use is the one aberlaas brings" {
  local script="const { createRequire } = require('node:module');
    const fromAberlaas = createRequire('$OROSHI_ROOT/node_modules/aberlaas-lint/package.json');
    console.log(fromAberlaas('prettier/package.json').version);"
  bats_run_zsh "node-global -e ${script@Q}"
  [[ "$status" -eq 0 ]]
  local expected="$output"

  bats_run_zsh "prettier --version"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "$expected" ]]
}

@test "formats an XML file from the repository" {
  bats_run_zsh "cd $OROSHI_ROOT && prettier --config $OROSHI_ROOT/prettier.config.js --stdin-filepath file.xml <$XML_FILE"
  [[ "$status" -eq 0 ]]
  [[ "$output" == '<root a="1" />' ]]
}

@test "formats an XML file from another folder" {
  bats_run_zsh "cd $BATS_TMP_DIR && prettier --config $OROSHI_ROOT/prettier.config.js --stdin-filepath file.xml <$XML_FILE"
  [[ "$status" -eq 0 ]]
  [[ "$output" == '<root a="1" />' ]]
}

@test "xml-fix formats a file" {
  bats_run_zsh "cd $BATS_TMP_DIR && xml-fix $XML_FILE"
  [[ "$status" -eq 0 ]]
  [[ "$(cat "$XML_FILE")" == '<root a="1" />' ]]
}
