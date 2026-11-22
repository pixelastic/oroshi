bats_load_library 'helper'

setup() {
  bats_tmp_dir

  # oroshi-job-scan.timer is in the unit folder, nothing else is
  bats_mock_env XDG_CONFIG_HOME "$BATS_TMP_DIR/config"
  mkdir -p "$BATS_TMP_DIR/config/systemd/user"
  touch "$BATS_TMP_DIR/config/systemd/user/oroshi-job-scan.timer"
}

@test "exits 0 when the job exists" {
  bats_run_zsh "job-exists scan"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "" ]]
}

@test "exits 1 when the job does not exist" {
  bats_run_zsh "job-exists other"
  [[ "$status" -eq 1 ]]
}

@test "exits 1 when no name is given" {
  bats_run_zsh "job-exists"
  [[ "$status" -eq 1 ]]
}
