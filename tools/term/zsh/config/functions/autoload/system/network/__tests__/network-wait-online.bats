bats_load_library 'helper'

setup() {
  bats_tmp_dir

  # Fake clock: each sleep records its call and jumps the shell clock 20 seconds ahead
  sleep() {
    echo "$@" >>"$BATS_TMP_DIR/sleeps"
    (( SECONDS += 20 ))
  }
  bats_mock sleep
}

@test "exits 0 immediately when already online" {
  network-is-online() { return 0; }
  bats_mock network-is-online

  bats_run_zsh "network-wait-online"
  [[ "$status" -eq 0 ]]
  [[ ! -f "$BATS_TMP_DIR/sleeps" ]]
}

@test "exits 0 when the machine comes online after a few polls" {
  # Offline for the first two polls, then online
  network-is-online() {
    echo x >>"$BATS_TMP_DIR/polls"
    (( $(wc --lines <"$BATS_TMP_DIR/polls") >= 3 ))
  }
  bats_mock network-is-online

  bats_run_zsh "network-wait-online"
  [[ "$status" -eq 0 ]]
  [[ "$(wc --lines <"$BATS_TMP_DIR/polls")" -eq 3 ]]
}

@test "polls every two seconds" {
  network-is-online() { return 1; }
  bats_mock network-is-online

  bats_run_zsh "network-wait-online 20"
  [[ "$(<"$BATS_TMP_DIR/sleeps")" == "2" ]]
}

@test "exits 1 when the timeout expires" {
  network-is-online() { return 1; }
  bats_mock network-is-online

  bats_run_zsh "network-wait-online 20"
  [[ "$status" -eq 1 ]]
}

@test "honors a custom timeout argument" {
  network-is-online() { return 1; }
  bats_mock network-is-online

  bats_run_zsh "network-wait-online 40"
  [[ "$(wc --lines <"$BATS_TMP_DIR/sleeps")" -eq 2 ]]
}

@test "uses 60 seconds when no argument is given" {
  network-is-online() { return 1; }
  bats_mock network-is-online

  bats_run_zsh "network-wait-online"
  [[ "$status" -eq 1 ]]
  [[ "$(wc --lines <"$BATS_TMP_DIR/sleeps")" -eq 3 ]]
}
