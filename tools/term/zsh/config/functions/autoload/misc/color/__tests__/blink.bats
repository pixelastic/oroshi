bats_load_library 'helper'

setup() {
  bats_tmp_dir
}

@test "blink wraps the text in SGR 5 and SGR 0" {
  bats_run_zsh "blink 'text'"
  [[ "$status" -eq 0 ]]
  [[ "$output" == $'\e[5mtext\e[0m' ]]
}

@test "blink --reply writes to REPLY without printing" {
  bats_run_zsh "blink --reply 'text'; print -rn -- \"[\$REPLY]\""
  [[ "$output" == $'[\e[5mtext\e[0m]' ]]
}

@test "blink keeps the color codes of an already colored text" {
  bats_run_zsh "blink \$'\e[38;5;2mdot\e[0m'"
  [[ "$output" == $'\e[5m\e[38;5;2mdot\e[0m\e[0m' ]]
}
