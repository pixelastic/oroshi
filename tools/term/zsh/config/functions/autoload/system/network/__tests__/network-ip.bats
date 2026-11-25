bats_load_library 'helper'

setup() {
  bats_tmp_dir
}

@test "prints the IP of the detected Interface" {
  network-interface() { echo "wlp0s20f3"; }
  ip() {
    echo "$@" >"$BATS_TMP_DIR/ip-args"
    echo "wlp0s20f3        UP             192.168.1.86/24 metric 600"
  }
  bats_mock network-interface ip

  bats_run_zsh "network-ip"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "192.168.1.86" ]]
  [[ "$(<"$BATS_TMP_DIR/ip-args")" == *"wlp0s20f3"* ]]
}

@test "exits 1 and prints nothing without Wi-Fi" {
  network-interface() { return 1; }
  bats_mock network-interface

  bats_run_zsh "network-ip"
  [[ "$status" -eq 1 ]]
  [[ "$output" == "" ]]
}

@test "exits 1 and prints nothing when the Interface has no IPv4 address" {
  network-interface() { echo "wlp0s20f3"; }
  ip() { echo "wlp0s20f3        UP"; }
  bats_mock network-interface ip

  bats_run_zsh "network-ip"
  [[ "$status" -eq 1 ]]
  [[ "$output" == "" ]]
}
