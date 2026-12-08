bats_load_library 'helper'

@test "lists only removable mounted drives" {
  lsblk() {
    cat <<'JSON'
{"blockdevices":[
{"mountpoint":"/media/tim/KEY","label":"KEY","size":"58G","rm":true},
{"mountpoint":"/","label":null,"size":"1T","rm":false},
{"mountpoint":null,"label":"X","size":"1G","rm":true}]}
JSON
  }
  bats_mock lsblk

  bats_run_zsh "usb-list-raw"
  [[ "$status" -eq 0 ]]
  [[ "$output" = "/media/tim/KEY▮KEY▮58G" ]]
}
