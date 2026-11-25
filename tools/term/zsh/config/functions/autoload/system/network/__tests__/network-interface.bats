bats_load_library 'helper'

setup() {
  bats_tmp_dir
}

@test "prints the interface name of the active Wi-Fi" {
  nmcli() {
    echo "lo:loopback:connected (externally)"
    echo "wlp0s20f3:wifi:connected"
    echo "docker0:bridge:connected (externally)"
    echo "p2p-dev-wlp0s20f3:wifi-p2p:disconnected"
  }
  bats_mock nmcli

  bats_run_zsh "network-interface"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "wlp0s20f3" ]]
}

@test "exits 1 and prints nothing without Wi-Fi" {
  nmcli() {
    echo "lo:loopback:connected (externally)"
    echo "enp3s0:ethernet:connected"
    echo "wlp0s20f3:wifi:disconnected"
  }
  bats_mock nmcli

  bats_run_zsh "network-interface"
  [[ "$status" -eq 1 ]]
  [[ "$output" == "" ]]
}
