bats_load_library 'helper'

setup() {
  bats_tmp_dir
}

@test "prints the SSID of the active Wi-Fi" {
  nmcli() {
    echo "no:85:Aircat"
    echo "yes:75:Waterfront"
    echo "no:59:Livebox-9FE0"
  }
  bats_mock nmcli

  bats_run_zsh "network-ssid"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "Waterfront" ]]
}

@test "keeps colons in the SSID" {
  nmcli() { echo "yes:75:My:Network"; }
  bats_mock nmcli

  bats_run_zsh "network-ssid"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "My:Network" ]]
}

@test "exits 1 and prints nothing without Wi-Fi" {
  nmcli() {
    echo "no:85:Aircat"
    echo "no:59:Livebox-9FE0"
  }
  bats_mock nmcli

  bats_run_zsh "network-ssid"
  [[ "$status" -eq 1 ]]
  [[ "$output" == "" ]]
}
