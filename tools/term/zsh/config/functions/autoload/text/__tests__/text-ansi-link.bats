bats_load_library 'helper'

@test "wraps the text in an OSC 8 hyperlink to the url" {
  bats_run_zsh "text-ansi-link 'Add login' 'https://x.io/27'"
  [[ "$status" -eq 0 ]]
  [[ "$output" == $'\e]8;;https://x.io/27\e\\Add login\e]8;;\e\\' ]]
}

@test "writes to REPLY with --reply, without echo" {
  bats_run_zsh "text-ansi-link --reply 'Add login' 'https://x.io/27'; print -r -- \"[\$REPLY]\""
  [[ "${#lines[@]}" -eq 1 ]]
  [[ "$output" == $'[\e]8;;https://x.io/27\e\\Add login\e]8;;\e\\]' ]]
}
