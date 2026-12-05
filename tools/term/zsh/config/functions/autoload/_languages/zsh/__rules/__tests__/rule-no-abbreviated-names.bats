bats_load_library 'helper'
bats_load_library 'rules-helper'

run_this_rule() {
  run_rule "${BATS_TEST_DIRNAME}/../rule-no-abbreviated-names.zsh" "zshLintRule_noAbbreviatedNames" "test.zsh" "$@"
}

@test "flags a suffix abbreviation in a local declaration" {
  run_this_rule 'local batDir'
  expect_rule_violation noAbbreviatedNames 1
}

@test "reports the expansion in the message" {
  run_this_rule 'local batDir'
  [[ "$output" == *"batDirectory"* ]]
}

@test "flags a prefix abbreviation" {
  run_this_rule 'local absPath'
  expect_rule_violation noAbbreviatedNames 1
  [[ "$output" == *"absolutePath"* ]]
}

@test "flags an assignment" {
  run_this_rule 'batDir="$1"'
  expect_rule_violation noAbbreviatedNames 1
}

@test "flags a local declaration with a value" {
  run_this_rule 'local batDir="$1"'
  expect_rule_violation noAbbreviatedNames 1
}

@test "flags a typeset declaration" {
  run_this_rule 'typeset batDir'
  expect_rule_violation noAbbreviatedNames 1
}

@test "flags a readonly declaration" {
  run_this_rule 'readonly batDir=x'
  expect_rule_violation noAbbreviatedNames 1
}

@test "flags a for loop variable" {
  run_this_rule 'for cfgFile in $files; do'
  expect_rule_violation noAbbreviatedNames 1
  [[ "$output" == *"configFile"* ]]
}

@test "flags the other data entries" {
  run_this_rule 'local errMsg' 'local fileIdx'
  expect_rule_violation noAbbreviatedNames 1
  expect_rule_violation noAbbreviatedNames 2
  [[ "$output" == *"errMessage"* ]]
  [[ "$output" == *"fileIndex"* ]]
}

@test "flags each name of a multi-name declaration" {
  run_this_rule 'local fine batDir'
  expect_rule_violation noAbbreviatedNames 1
}

@test "clean — full word directory" {
  run_this_rule 'local directory'
  expect_clean
}

@test "clean — dirt is not Dir" {
  run_this_rule 'local dirt'
  expect_clean
}

@test "clean — Dir alone" {
  run_this_rule 'local Dir'
  expect_clean
}

@test "clean — uppercase constant" {
  run_this_rule 'LAPTOP_DIR="$1"'
  expect_clean
}

@test "clean — function name containing an abbreviation" {
  run_this_rule 'function batDir() {' 'cfgLoad() {'
  expect_clean
}

@test "clean — abbreviation only used, not declared" {
  run_this_rule 'echo "$batDir"'
  expect_clean
}

@test "clean — comment line" {
  run_this_rule '# local batDir'
  expect_clean
}
