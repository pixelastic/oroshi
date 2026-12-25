bats_load_library 'helper'

setup() {
  bats_tmp_dir
}

@test "prints its version from any folder" {
  bats_run_zsh "cd $BATS_TMP_DIR && dev-browser --version"
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"1.0.0"* ]]
}

# process-detach starts it through setsid, which cannot run a ZSH function
@test "starts from a caller that is not ZSH" {
  bats_run_zsh "setsid --wait dev-browser --version"
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"1.0.0"* ]]
}
