bats_load_library 'helper'

# Fixture tree mirroring the folders of a repo: it is the OROSHI_ROOT of each test
setup() {
  bats_tmp_dir
  AUTOLOAD_DIR="$BATS_TMP_DIR/tools/term/zsh/config/functions/autoload"
  PRIVATE_DIR="$BATS_TMP_DIR/private/tools/term/zsh/config/functions/autoload"
  BIN_DIR="$BATS_TMP_DIR/scripts/bin"
  mkdir -p "$AUTOLOAD_DIR/misc" "$PRIVATE_DIR/misc" "$BIN_DIR"
}

@test "fails and lists the helper when it lacks the handler line" {
  echo -e "# Does a thing\nsource helper-help-handler || return 0\necho ok" > "$AUTOLOAD_DIR/misc/good"
  echo -e "# Does another thing\necho ok" > "$AUTOLOAD_DIR/misc/bad"

  bats_run_zsh "OROSHI_ROOT=$BATS_TMP_DIR helper-help-missing-list"
  [[ "$status" -ne 0 ]]
  [[ "$output" == "$AUTOLOAD_DIR/misc/bad" ]]
}

@test "passes when every helper has the handler line" {
  echo -e "# Does a thing\nsource helper-help-handler || return 0\necho ok" > "$AUTOLOAD_DIR/misc/good"
  echo -e "# Does a private thing\nsource helper-help-handler || return 0\necho ok" > "$PRIVATE_DIR/misc/secret"

  bats_run_zsh "OROSHI_ROOT=$BATS_TMP_DIR helper-help-missing-list"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "" ]]
}

@test "lists helpers of the private autoload folder" {
  echo -e "# Does a private thing\necho ok" > "$PRIVATE_DIR/misc/secret"

  bats_run_zsh "OROSHI_ROOT=$BATS_TMP_DIR helper-help-missing-list"
  [[ "$status" -ne 0 ]]
  [[ "$output" == "$PRIVATE_DIR/misc/secret" ]]
}

@test "lists the zsh scripts of scripts/bin" {
  echo -e "#!/usr/bin/env zsh\n# Does a script thing\necho ok" > "$BIN_DIR/my-script"

  bats_run_zsh "OROSHI_ROOT=$BATS_TMP_DIR helper-help-missing-list"
  [[ "$status" -ne 0 ]]
  [[ "$output" == "$BIN_DIR/my-script" ]]
}

@test "ignores the scripts of scripts/bin that are not zsh" {
  echo -e "#!/usr/bin/env node\nconsole.log('ok')" > "$BIN_DIR/node-script"
  echo -e "#!/usr/bin/env bash\necho ok" > "$BIN_DIR/bash-script"
  printf '\177ELF\002\001\001' > "$BIN_DIR/binary"

  bats_run_zsh "OROSHI_ROOT=$BATS_TMP_DIR helper-help-missing-list"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "" ]]
}

@test "ignores files whose path contains __" {
  mkdir -p "$AUTOLOAD_DIR/misc/__tests__" "$BIN_DIR/__docs"
  echo -e "# A test\necho ok" > "$AUTOLOAD_DIR/misc/__tests__/misc.bats"
  echo -e "#!/usr/bin/env zsh\n# A doc\necho ok" > "$BIN_DIR/__docs/doc"

  bats_run_zsh "OROSHI_ROOT=$BATS_TMP_DIR helper-help-missing-list"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "" ]]
}

@test "ignores helper-help-handler itself" {
  echo -e "#!/usr/bin/env zsh\n# The handler\nreturn 0" > "$BIN_DIR/helper-help-handler"

  bats_run_zsh "OROSHI_ROOT=$BATS_TMP_DIR helper-help-missing-list"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "" ]]
}

@test "tolerates a missing private folder" {
  rm -rf "$BATS_TMP_DIR/private"

  bats_run_zsh "OROSHI_ROOT=$BATS_TMP_DIR helper-help-missing-list"
  [[ "$status" -eq 0 ]]
}

# The real audit: this is what enforces the handler line on every new helper
@test "every helper of the repo has the handler line" {
  bats_run_zsh "helper-help-missing-list"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "" ]]
}

@test "answers --help for a sample of helpers from several domains" {
  local helper
  for helper in slugify git-branch-current json-lint helper-path file-documentation; do
    bats_run_zsh "helper-documentation $helper"
    local expected="$output"

    bats_run_zsh "$helper --help"
    [[ "$status" -eq 0 ]] || { echo "$helper failed"; return 1; }
    [[ "$output" != "" ]] || { echo "$helper printed nothing"; return 1; }
    [[ "$output" == "$expected" ]] || { echo "$helper printed another text"; return 1; }
  done
}
