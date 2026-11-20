bats_load_library 'helper'

@test "puts back the links extracted from a text" {
  bats_run_zsh "text-ansi-link --reply foo https://a.io; local linked=\$REPLY; text-ansi-link-extract --reply \"pre \$linked post\"; text-ansi-link-restore --reply \"\${reply[@]}\"; [[ \"\$REPLY\" == \"pre \$linked post\" ]] && echo same"
  [[ "$output" == "same" ]]
}

@test "restores several hyperlinks with their own url" {
  bats_run_zsh "text-ansi-link-restore --reply \$'\e[1001mfoo\e[9999m \e[1002mbar\e[9999m' https://a.io https://b.io; print -r -- \"\$REPLY\""
  [[ "$output" == $'\e]8;;https://a.io\e\\foo\e]8;;\e\\ \e]8;;https://b.io\e\\bar\e]8;;\e\\' ]]
}

@test "closes a hyperlink cut before its end marker" {
  bats_run_zsh "text-ansi-link-restore --reply \$'\e[1001mfo…' https://a.io; print -r -- \"\$REPLY\""
  [[ "$output" == $'\e]8;;https://a.io\e\\fo…\e]8;;\e\\' ]]
}

@test "does not close a hyperlink that is already closed" {
  bats_run_zsh "text-ansi-link-restore --reply \$'\e[1001mfoo\e[9999m bar' https://a.io; print -r -- \"\$REPLY\""
  [[ "$output" == $'\e]8;;https://a.io\e\\foo\e]8;;\e\\ bar' ]]
}

@test "leaves a text without marker unchanged" {
  bats_run_zsh "text-ansi-link-restore --reply 'plain text'; print -r -- \"\$REPLY\""
  [[ "$output" == "plain text" ]]
}
