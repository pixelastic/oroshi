bats_load_library 'helper'

setup() {
  bats_tmp_dir

  # Fixture with one tagged slow test, one untagged test
  cat > "$BATS_TMP_DIR/fixture.bats" <<'EOF'
# bats test_tags=slow
@test "slow one" { true; }

@test "plain one" { true; }
EOF
}

@test "does not run a test tagged slow by default" {
  bats_run_zsh "bats $BATS_TMP_DIR/fixture.bats"
  [[ "$status" -eq 0 ]]
  [[ "$output" != *"slow one"* ]]
}

@test "runs a test tagged slow with --slow" {
  bats_run_zsh "bats --slow $BATS_TMP_DIR/fixture.bats"
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"slow one"* ]]
}

@test "runs a test without tag by default" {
  bats_run_zsh "bats $BATS_TMP_DIR/fixture.bats"
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"plain one"* ]]
}

@test "runs a test without tag with --slow" {
  bats_run_zsh "bats --slow $BATS_TMP_DIR/fixture.bats"
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"plain one"* ]]
}

@test "runs a test file from the repository" {
  bats_run_zsh "cd $OROSHI_ROOT; bats $BATS_TMP_DIR/fixture.bats"

  [[ "$status" -eq 0 ]]
  [[ "$output" == *"plain one"* ]]
}

@test "runs a test file from another folder" {
  # Outside a worktree, bats reads ~/.oroshi: point it to the code under test
  mkdir -p "$BATS_TMP_DIR/home"
  ln -s "$OROSHI_ROOT" "$BATS_TMP_DIR/home/.oroshi"

  bats_run_zsh "cd /; HOME=$BATS_TMP_DIR/home; bats $BATS_TMP_DIR/fixture.bats"

  [[ "$status" -eq 0 ]]
  [[ "$output" == *"plain one"* ]]
}
