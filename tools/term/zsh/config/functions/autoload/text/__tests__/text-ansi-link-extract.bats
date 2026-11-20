bats_load_library 'helper'

@test "takes each hyperlink out of its text, and keeps zero-width markers" {
  bats_run_zsh "text-ansi-link --reply foo https://a.io; text-ansi-link-extract --reply \"pre \$REPLY post\"; print -r -- \"\${reply[1]}\""
  [[ "$output" == $'pre \e[1001mfoo\e[9999m post' ]]
}

@test "returns the links in reply, in order" {
  bats_run_zsh "text-ansi-link --reply foo https://a.io; local a=\$REPLY; text-ansi-link --reply bar https://b.io; text-ansi-link-extract --reply \"\$a \$REPLY\"; print -r -- \"\${(j: :)reply[2,-1]}\""
  [[ "$output" == "https://a.io https://b.io" ]]
}

@test "numbers the markers one per hyperlink" {
  bats_run_zsh "text-ansi-link --reply foo https://a.io; local a=\$REPLY; text-ansi-link --reply bar https://b.io; text-ansi-link-extract --reply \"\$a \$REPLY\"; print -r -- \"\${reply[1]}\""
  [[ "$output" == $'\e[1001mfoo\e[9999m \e[1002mbar\e[9999m' ]]
}

@test "leaves a text without hyperlink unchanged, with no url" {
  bats_run_zsh "text-ansi-link-extract --reply 'plain text'; print -r -- \"\${reply[1]}|\${#reply}\""
  [[ "$output" == "plain text|1" ]]
}

@test "echoes the text without links when --reply is omitted" {
  bats_run_zsh "text-ansi-link --reply foo https://a.io; text-ansi-link-extract \"\$REPLY\""
  [[ "$output" == $'\e[1001mfoo\e[9999m' ]]
}
