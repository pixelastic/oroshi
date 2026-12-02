# Turn a byte count into a fixed-width colored size, with the colors of ls
# Sourced by helpers, never called from the shell. Its functions are private: their names start with __dl.
# Usage:
# $ source size.zsh
# $ __dlSizeCell 2048      # "2.0K": 3 chars of value, 1 char of unit
# $ __dlSizeCell ""        # "  -" and a blank unit, for an unknown size
# Value and unit are padded before they are colored, and every cell has the same
# number of color codes, so `column` aligns them.

# Print the colored size of a byte count
function __dlSizeCell() {
  setopt local_options err_return

  local bytes="$1"
  local value="-"
  local unit=""

  if [[ "$bytes" != "" ]]; then
    local humanSize="$(numfmt --to=iec "$bytes")"
    value="$humanSize"

    # A size under 1K has no unit
    if [[ "${humanSize: -1}" == [A-Z] ]]; then
      value="${humanSize%?}"
      unit="${humanSize: -1}"
    fi
  fi

  echo "$(colorize "${(l:3:)value}" neutral)$(colorize "${(r:1:)unit}" punctuation)"
}
