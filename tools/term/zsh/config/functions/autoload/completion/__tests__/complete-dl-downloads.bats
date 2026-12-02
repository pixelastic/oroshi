bats_load_library 'helper'

setup() {
  bats_tmp_dir

  dl-list-raw() {
    echo "20260101-0932-ccc▮c.bin▮wget▮local▮/tmp▮done▮100▮100▮100▮2026-01-01T09:32:00+01:00"
    echo "20260101-0931-bbb▮b.bin▮wget▮local▮/tmp▮running▮▮▮▮2026-01-01T09:31:00+01:00"
    echo "20260101-0930-aaa▮a.bin▮wget▮local▮/tmp▮running▮50▮100▮50▮2026-01-01T09:30:00+01:00"
    echo "20260101-0929-ddd▮d.bin▮wget▮local▮/tmp▮cancelled▮10▮100▮10▮2026-01-01T09:29:00+01:00"
    echo "20260101-0928-eee▮e.bin▮wget▮local▮/tmp▮queued▮0▮▮0▮2026-01-01T09:28:00+01:00"
  }
  bats_mock dl-list-raw
}

@test "lists queued and running Downloads, not ended ones" {
  bats_run_zsh "complete-dl-downloads"
  [[ "$status" -eq 0 ]]
  [[ "${#lines[@]}" -eq 3 ]]
  [[ "$output" == *"aaa"* ]]
  [[ "$output" == *"bbb"* ]]
  [[ "$output" == *"eee"* ]]
  [[ "$output" != *"ccc"* ]]
  [[ "$output" != *"ddd"* ]]
}

@test "shows id, title and percent" {
  bats_run_zsh "complete-dl-downloads"
  [[ "${lines[1]}" == "20260101-0930-aaa:a.bin 50%" ]]
}

@test "shows id, title and queued for a queued Download, without a percent" {
  bats_run_zsh "complete-dl-downloads"
  [[ "${lines[2]}" == "20260101-0928-eee:e.bin queued" ]]
}

@test "omits the percent when it is unknown" {
  bats_run_zsh "complete-dl-downloads"
  [[ "${lines[0]}" == "20260101-0931-bbb:b.bin" ]]
}

@test "prints nothing when no Download exists" {
  dl-list-raw() { :; }
  bats_mock dl-list-raw

  bats_run_zsh "complete-dl-downloads"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "" ]]
}
