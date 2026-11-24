bats_load_library 'helper'

setup() {
  bats_tmp_dir
  mkdir -p "$BATS_TMP_DIR/docs/sub"
}

@test "passes a Markdown file through" {
  touch "$BATS_TMP_DIR/docs/a.md"
  bats_run_zsh "documentation-tighten-start $BATS_TMP_DIR/docs/a.md"
  [[ "$status" -eq 0 ]]
  expect_json '.status' 'ready'
  expect_json '.targets[0].path' "$BATS_TMP_DIR/docs/a.md"
}

@test "maps a directory to its README.md" {
  touch "$BATS_TMP_DIR/docs/README.md" "$BATS_TMP_DIR/docs/index.md"
  bats_run_zsh "documentation-tighten-start $BATS_TMP_DIR/docs"
  [[ "$status" -eq 0 ]]
  expect_json '.targets[0].path' "$BATS_TMP_DIR/docs/README.md"
}

@test "falls back to index.md" {
  touch "$BATS_TMP_DIR/docs/index.md" "$BATS_TMP_DIR/docs/SKILL.md"
  bats_run_zsh "documentation-tighten-start $BATS_TMP_DIR/docs"
  expect_json '.targets[0].path' "$BATS_TMP_DIR/docs/index.md"
}

@test "accepts INDEX.md" {
  touch "$BATS_TMP_DIR/docs/INDEX.md"
  bats_run_zsh "documentation-tighten-start $BATS_TMP_DIR/docs"
  expect_json '.targets[0].path' "$BATS_TMP_DIR/docs/INDEX.md"
}

@test "falls back to SKILL.md" {
  touch "$BATS_TMP_DIR/docs/SKILL.md"
  bats_run_zsh "documentation-tighten-start $BATS_TMP_DIR/docs"
  expect_json '.targets[0].path' "$BATS_TMP_DIR/docs/SKILL.md"
}

@test "does not match readme.md in lowercase" {
  touch "$BATS_TMP_DIR/docs/readme.md"
  bats_run_zsh "documentation-tighten-start $BATS_TMP_DIR/docs"
  [[ "$status" -eq 1 ]]
  expect_json '.status' 'error'
}

@test "fails on a directory without entry file" {
  bats_run_zsh "documentation-tighten-start $BATS_TMP_DIR/docs"
  [[ "$status" -eq 1 ]]
  expect_json '.status' 'error'
  [[ "$output" == *"$BATS_TMP_DIR/docs"* ]]
}

@test "fails on a missing path" {
  bats_run_zsh "documentation-tighten-start $BATS_TMP_DIR/nope.md"
  [[ "$status" -eq 1 ]]
  expect_json '.status' 'error'
}

@test "fails on a non-Markdown file" {
  touch "$BATS_TMP_DIR/docs/a.txt"
  bats_run_zsh "documentation-tighten-start $BATS_TMP_DIR/docs/a.txt"
  [[ "$status" -eq 1 ]]
  expect_json '.status' 'error'
}

@test "fails on a URL" {
  bats_run_zsh "documentation-tighten-start https://example.com/a.md"
  [[ "$status" -eq 1 ]]
  expect_json '.status' 'error'
}

@test "fails without argument" {
  bats_run_zsh "documentation-tighten-start"
  [[ "$status" -eq 1 ]]
  expect_json '.status' 'error'
}

@test "one bad path fails the whole call" {
  touch "$BATS_TMP_DIR/docs/a.md"
  bats_run_zsh "documentation-tighten-start $BATS_TMP_DIR/docs/a.md $BATS_TMP_DIR/nope.md"
  [[ "$status" -eq 1 ]]
  expect_json '.status' 'error'
}

@test "deduplicates targets" {
  touch "$BATS_TMP_DIR/docs/README.md"
  bats_run_zsh "documentation-tighten-start $BATS_TMP_DIR/docs $BATS_TMP_DIR/docs/README.md"
  [[ "$status" -eq 0 ]]
  expect_json '.targets | length' '1'
}

@test "finds the glossary in the directory of the entry file" {
  touch "$BATS_TMP_DIR/docs/README.md" "$BATS_TMP_DIR/docs/GLOSSARY.md"
  bats_run_zsh "documentation-tighten-start $BATS_TMP_DIR/docs"
  expect_json '.targets[0].glossary' "$BATS_TMP_DIR/docs/GLOSSARY.md"
}

@test "finds the glossary in a parent directory" {
  touch "$BATS_TMP_DIR/docs/GLOSSARY.md" "$BATS_TMP_DIR/docs/sub/a.md"
  bats_run_zsh "documentation-tighten-start $BATS_TMP_DIR/docs/sub/a.md"
  expect_json '.targets[0].glossary' "$BATS_TMP_DIR/docs/GLOSSARY.md"
}

@test "does not match glossary.md in lowercase" {
  touch "$BATS_TMP_DIR/docs/glossary.md" "$BATS_TMP_DIR/docs/a.md"
  bats_run_zsh "documentation-tighten-start $BATS_TMP_DIR/docs/a.md"
  expect_json '.targets[0].glossary' 'null'
}

@test "returns paths as absolute" {
  touch "$BATS_TMP_DIR/docs/a.md"
  bats_run_zsh "cd $BATS_TMP_DIR && documentation-tighten-start docs/a.md"
  expect_json '.targets[0].path' "$BATS_TMP_DIR/docs/a.md"
}
