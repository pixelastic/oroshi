bats_load_library 'helper'

setup() {
  bats_tmp_dir
}

# Remove OSC 8 hyperlink sequences, keep the visible text
strip_osc8() {
  printf '%s' "$1" | sed 's/\x1b\]8;;[^\x1b]*\x1b\\//g'
}

@test "aligns two columns" {
  bats_run_zsh "table 'foo▮bar'"
  [[ "$status" -eq 0 ]]
  [[ "$output" = "foo  bar" ]]
}

@test "accepts piped input" {
  bats_run_zsh "printf 'foo▮bar' | table"
  [[ "$status" -eq 0 ]]
  [[ "$output" = "foo  bar" ]]
}

@test "no ellipsis when content fits within terminal width" {
  terminal-width() { REPLY=40; }
  bats_mock terminal-width
  bats_run_zsh "table 'col▮short'"
  [[ "$status" -eq 0 ]]
  [[ "$output" != *"…"* ]]
}

@test "adds ellipsis to last column when line overflows terminal width" {
  terminal-width() { REPLY=14; }
  bats_mock terminal-width
  bats_run_zsh "table 'col▮this is a very long message'"
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"…"* ]]
  local stripped
  stripped="$(bats_strip_ansi "$output")"
  [[ ${#stripped} -le 14 ]]
}

@test "adds ellipsis when piped ANSI-colored line overflows terminal width" {
  terminal-width() { REPLY=14; }
  bats_mock terminal-width
  printf 'col▮\033[31mthis is a very long red message\033[0m' > "$BATS_TMP_DIR/input.txt"
  bats_run_zsh "cat $BATS_TMP_DIR/input.txt | table"
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"…"* ]]
  local stripped
  stripped="$(bats_strip_ansi "$output")"
  [[ ${#stripped} -le 14 ]]
}

@test "preserves ANSI color codes in non-truncated output" {
  printf 'col▮\033[31mred\033[0m' > "$BATS_TMP_DIR/input.txt"
  bats_run_zsh "cat $BATS_TMP_DIR/input.txt | table"
  [[ "$status" -eq 0 ]]
  [[ "$output" == *$'\033[31m'* ]]
}

@test "does not corrupt ANSI ESC bytes when last column is truncated" {
  terminal-width() { REPLY=10; }
  bats_mock terminal-width
  printf 'a▮\033[31mlong colored message\033[0m' > "$BATS_TMP_DIR/input.txt"
  bats_run_zsh "cat $BATS_TMP_DIR/input.txt | table"
  [[ "$status" -eq 0 ]]
  [[ "$output" == *$'\033'* ]]
  [[ "$output" != *$'\xef\xbf\xbd'* ]]
}

@test "does not truncate the padding of a short row next to a longer one" {
  terminal-width() { REPLY=15; }
  bats_mock terminal-width
  bats_run_zsh "table 'ab▮Framer▮
cd▮A much longer name▮'"
  [[ "$status" -eq 0 ]]
  [[ "${lines[0]}" == "ab  Framer" ]]
  [[ "${lines[1]}" == *"…" ]]
}

@test "prefers the argument over an inherited pipe" {
  bats_run_zsh "echo 'ignored▮input' | table 'foo▮bar'"
  [[ "$status" -eq 0 ]]
  [[ "$output" = "foo  bar" ]]
}

@test "aligns columns as if the hyperlink were plain text" {
  printf 'ab▮\033]8;;https://example.com/a\033\134link\033]8;;\033\134▮end\nlonger▮x▮y' > "$BATS_TMP_DIR/input.txt"
  bats_run_zsh "cat $BATS_TMP_DIR/input.txt | table"
  [[ "$status" -eq 0 ]]
  [[ "$(strip_osc8 "${lines[0]}")" == "ab      link  end" ]]
  [[ "${lines[1]}" == "longer  x     y" ]]
}

@test "restores the hyperlink around its text" {
  printf 'ab▮\033]8;;https://example.com/a\033\134link\033]8;;\033\134' > "$BATS_TMP_DIR/input.txt"
  bats_run_zsh "cat $BATS_TMP_DIR/input.txt | table"
  [[ "$status" -eq 0 ]]
  [[ "$output" == *$'\033]8;;https://example.com/a\033\134link\033]8;;\033\134'* ]]
}

@test "restores several hyperlinks on different lines" {
  printf '\033]8;;https://example.com/1\033\134one\033]8;;\033\134▮a\n\033]8;;https://example.com/2\033\134two\033]8;;\033\134▮b' > "$BATS_TMP_DIR/input.txt"
  bats_run_zsh "cat $BATS_TMP_DIR/input.txt | table"
  [[ "$status" -eq 0 ]]
  [[ "${lines[0]}" == *$'\033]8;;https://example.com/1\033\134one\033]8;;\033\134'* ]]
  [[ "${lines[1]}" == *$'\033]8;;https://example.com/2\033\134two\033]8;;\033\134'* ]]
}

@test "keeps the hyperlink when the line is truncated to the terminal width" {
  terminal-width() { REPLY=10; }
  bats_mock terminal-width
  printf 'a▮\033]8;;https://example.com/a\033\134a long linked text\033]8;;\033\134' > "$BATS_TMP_DIR/input.txt"
  bats_run_zsh "cat $BATS_TMP_DIR/input.txt | table"
  [[ "$status" -eq 0 ]]
  [[ "$output" == *$'\033]8;;https://example.com/a\033\134'* ]]
  [[ "$output" == *"…"* ]]
  local stripped
  stripped="$(strip_osc8 "$(bats_strip_ansi "$output")")"
  [[ ${#stripped} -le 10 ]]
  # The link must be closed so it does not leak into the next line
  [[ "$output" == *$'\033]8;;\033\134'* ]]
}

@test "prints rows without hyperlink exactly as before" {
  bats_run_zsh "table 'ab▮one
longer▮two'"
  [[ "$status" -eq 0 ]]
  [[ "${lines[0]}" == "ab      one" ]]
  [[ "${lines[1]}" == "longer  two" ]]
}
