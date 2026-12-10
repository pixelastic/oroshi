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
