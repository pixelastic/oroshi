bats_load_library 'helper'

@test "date-month-length gives 29 days to February of a leap year" {
  bats_run_zsh "date-month-length 2024-02"
  [[ "$status" -eq 0 ]]
  [[ "$output" = "29" ]]
}

@test "date-month-length gives 28 days to February of a century year" {
  bats_run_zsh "date-month-length 1900-02"
  [[ "$output" = "28" ]]
}

@test "date-is-valid accepts a year, a month and a day" {
  bats_run_zsh "date-is-valid 2024 && date-is-valid 2024-02 && date-is-valid 2024-02-29"
  [[ "$status" -eq 0 ]]
}

@test "date-is-valid rejects the 30th of February" {
  bats_run_zsh "date-is-valid 2024-02-30"
  [[ "$status" -eq 1 ]]
}

@test "date-is-valid rejects a malformed date" {
  bats_run_zsh "date-is-valid 24-02"
  [[ "$status" -eq 1 ]]
}

@test "date-expand keeps a full date" {
  bats_run_zsh "date-expand --last 2024-03-05"
  [[ "$output" = "2024-03-05" ]]
}

@test "date-expand gives the first day of a month and of a year" {
  bats_run_zsh "date-expand 2024-03; date-expand 2024"
  [[ "$output" = $'2024-03-01\n2024-01-01' ]]
}

@test "date-expand gives the last day of a month and of a year" {
  bats_run_zsh "date-expand --last 2024-02; date-expand --last 2024"
  [[ "$output" = $'2024-02-29\n2024-12-31' ]]
}

@test "date-relative prints seconds below 90 seconds" {
  bats_run_zsh "DATE_RELATIVE_NOW=2024-06-15T12:00:00Z date-relative 2024-06-15T11:59:30Z; DATE_RELATIVE_NOW=2024-06-15T12:00:00Z date-relative 2024-06-15T11:58:31Z"
  [[ "$output" = $'30 seconds ago\n89 seconds ago' ]]
}

@test "date-relative switches unit at git's minute, hour and day thresholds" {
  bats_run_zsh "
    export DATE_RELATIVE_NOW=2024-06-15T12:00:00Z
    for date in 2024-06-15T11:58:30Z 2024-06-15T10:30:31Z 2024-06-15T10:30:30Z 2024-06-14T00:31:00Z 2024-06-14T00:00:00Z 2024-06-02T01:00:00Z; do
      date-relative \$date
    done
  "
  [[ "$output" = $'2 minutes ago\n89 minutes ago\n2 hours ago\n35 hours ago\n2 days ago\n13 days ago' ]]
}

@test "date-relative switches to weeks at 14 days and to months at 70 days" {
  bats_run_zsh "
    export DATE_RELATIVE_NOW=2024-06-15T12:00:00Z
    for date in 2024-06-01T12:00:00Z 2024-04-07T12:00:00Z 2024-04-06T12:00:00Z 2023-06-17T12:00:00Z; do
      date-relative \$date
    done
  "
  [[ "$output" = $'2 weeks ago\n10 weeks ago\n2 months ago\n12 months ago' ]]
}

@test "date-relative prints years alone, then years with months" {
  bats_run_zsh "
    export DATE_RELATIVE_NOW=2024-06-15T12:00:00Z
    for date in 2023-06-16T12:00:00Z 2023-02-01T12:00:00Z 2019-06-18T12:00:00Z 2019-06-17T12:00:00Z 2018-06-07T12:00:00Z; do
      date-relative \$date
    done
  "
  [[ "$output" = $'1 year ago\n1 year, 4 months ago\n5 years ago\n5 years ago\n6 years ago' ]]
}

@test "date-relative uses singular for 1 and plural otherwise" {
  bats_run_zsh "
    export DATE_RELATIVE_NOW=2024-06-15T12:00:00Z
    for date in 2024-06-15T11:59:59Z 2024-06-15T11:59:58Z 2023-06-16T12:00:00Z 2023-05-31T12:00:00Z 2023-02-01T12:00:00Z; do
      date-relative \$date
    done
  "
  [[ "$output" = $'1 second ago\n2 seconds ago\n1 year ago\n1 year, 1 month ago\n1 year, 4 months ago' ]]
}

@test "date-relative prints nothing for an empty argument" {
  bats_run_zsh "date-relative ''"
  [[ "$status" -eq 0 ]]
  [[ "$output" = "" ]]
}

@test "date-relative prints a future date as in followed by the same units" {
  bats_run_zsh "
    export DATE_RELATIVE_NOW=2024-06-15T12:00:00Z
    for date in 2024-06-15T12:00:30Z 2024-06-15T14:00:00Z 2024-06-17T12:00:00Z; do
      date-relative \$date
    done
  "
  [[ "$output" = $'in 30 seconds\nin 2 hours\nin 2 days' ]]
}
