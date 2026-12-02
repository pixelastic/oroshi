# Turn a byte count into a fixed-width colored size, with the colors of ls
# Sourced by helpers, never called from the shell. Its functions are private: their names start with __dl.
# Usage:
# $ source size.zsh
# $ __dlSizeCell 2048      # "2.0K": 3 chars of value, 1 char of unit
# $ __dlSizeCell ""        # "  -" and a blank unit, for an unknown size
# $ __dlSizeCell --reply 2048   # Writes to $REPLY instead of printing, no subshell needed
# Value and unit are padded before they are colored, and every cell has the same
# number of color codes, so `column` aligns them.

# Print the colored size of a byte count
# With --reply, write it to $REPLY instead, which saves a subshell
function __dlSizeCell() {
  setopt local_options err_return

  local flagReply
  zparseopts -E -D -reply=flagReply

  local bytes="$1"
  local value="-"
  local unit=""

  if [[ "$bytes" != "" ]]; then
    # Same rounding as numfmt --to=iec (rounds up), without the fork. The unit changes
    # at 1000 units, not 1024, so the value never has more than 3 digits
    local units=("" K M G T P E)
    local divisor=1
    local unitIndex=1
    while (( bytes >= divisor * 1000 && unitIndex < 7 )); do
      (( divisor *= 1024, unitIndex++ ))
    done

    # Rounding up 999.5K gives 1000K, which is 1.0M
    if (( unitIndex > 1 && (bytes + divisor - 1) / divisor >= 1000 && unitIndex < 7 )); then
      (( divisor *= 1024, unitIndex++ ))
    fi

    # A size under 1K has no unit. Under 10 it keeps one decimal
    value="$bytes"
    if (( unitIndex > 1 )); then
      local tenths=$(( (bytes * 10 + divisor - 1) / divisor ))
      value="$(( (bytes + divisor - 1) / divisor ))"
      (( tenths < 100 )) && value="$((tenths / 10)).$((tenths % 10))"
      unit="${units[unitIndex]}"
    fi
  fi

  colorize --reply "${(l:3:)value}" neutral
  local valueCell="$REPLY"
  colorize --reply "${(r:1:)unit}" punctuation
  REPLY="${valueCell}${REPLY}"

  [[ ${#flagReply} == 1 ]] && return 0
  print -r -- "$REPLY"
}
