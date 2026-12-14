bats_load_library 'helper'

setup() {
  bats_tmp_dir
  export HOME="$BATS_TMP_DIR/home"
  mkdir -p "$HOME"
  INSTALL="$BATS_TEST_DIRNAME/../install"
}

@test "creates every folder of the target layout" {
  run "$INSTALL"
  [[ "$status" -eq 0 ]]
  for folder in bin opt clone dev state vault worktrees scratch tmp; do
    [[ -d "$HOME/local/$folder" ]]
  done
}

@test "succeeds when run twice and changes nothing" {
  "$INSTALL"
  before="$(find "$HOME" | sort)"

  run "$INSTALL"
  [[ "$status" -eq 0 ]]
  [[ "$(find "$HOME" | sort)" = "$before" ]]
}

@test "does not create etc, src or www" {
  run "$INSTALL"
  [[ "$status" -eq 0 ]]
  for folder in etc src www; do
    [[ ! -e "$HOME/local/$folder" ]]
  done
}
