bats_load_library 'helper'

setup() {
  bats_tmp_dir
}

@test "reports version 1.2.1 from any folder" {
  bats_run_zsh "cd $BATS_TMP_DIR && live-server --version"
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"1.2.1"* ]]
}
