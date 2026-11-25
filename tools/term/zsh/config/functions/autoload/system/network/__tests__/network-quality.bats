bats_load_library 'helper'

setup() {
  bats_tmp_dir
}

@test "prints only the signal of the active Wi-Fi on the Interface" {
  network-interface() { echo "wlp0s20f3"; }
  nmcli() {
    echo "$@" >"$BATS_TMP_DIR/nmcli-args"
    echo "no:85:Aircat"
    echo "yes:75:Waterfront"
    echo "no:59:Livebox-9FE0"
  }
  bats_mock network-interface nmcli

  bats_run_zsh "network-quality"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "75" ]]
  [[ "$(<"$BATS_TMP_DIR/nmcli-args")" == *"wlp0s20f3"* ]]
}

@test "exits 1 and prints nothing without Wi-Fi" {
  network-interface() { return 1; }
  bats_mock network-interface

  bats_run_zsh "network-quality"
  [[ "$status" -eq 1 ]]
  [[ "$output" == "" ]]
}

@test "exits 1 and prints nothing when no network is in use" {
  network-interface() { echo "wlp0s20f3"; }
  nmcli() { echo "no:85:Aircat"; }
  bats_mock network-interface nmcli

  bats_run_zsh "network-quality"
  [[ "$status" -eq 1 ]]
  [[ "$output" == "" ]]
}
