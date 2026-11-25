bats_load_library 'helper'

setup() {
  bats_tmp_dir
}

@test "prints the average rounded to whole milliseconds" {
  ping() {
    echo "5 packets transmitted, 5 received, 0% packet loss, time 804ms"
    echo "rtt min/avg/max/mdev = 10.123/42.567/50.000/3.000 ms"
  }
  bats_mock ping

  bats_run_zsh "network-ping"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "43" ]]
}

@test "exits 1 and prints nothing when the ping fails" {
  ping() { return 1; }
  bats_mock ping

  bats_run_zsh "network-ping"
  [[ "$status" -eq 1 ]]
  [[ "$output" == "" ]]
}

@test "leaves no file in the temp folder" {
  ping() { echo "rtt min/avg/max/mdev = 10.123/42.567/50.000/3.000 ms"; }
  bats_mock ping
  bats_mock_env TMPDIR "$BATS_TMP_DIR/tmp"
  mkdir "$BATS_TMP_DIR/tmp"

  bats_run_zsh "network-ping"
  [[ "$status" -eq 0 ]]
  [[ "$(ls -A "$BATS_TMP_DIR/tmp")" == "" ]]
}

@test "exits 1 and prints nothing on total packet loss" {
  ping() {
    echo "5 packets transmitted, 0 received, 100% packet loss, time 804ms"
    return 1
  }
  bats_mock ping

  bats_run_zsh "network-ping"
  [[ "$status" -eq 1 ]]
  [[ "$output" == "" ]]
}
