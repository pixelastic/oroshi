# Turn a State or an Engine into the icon that dl-list shows
# Sourced by helpers, never called from the shell. Its functions are private: their names start with __dl.
# Usage:
# $ source icon.zsh
# $ __dlIconState running   # The colored icon of the State (queued, running, done, failed, ended, cancelled, unreachable)
# $ __dlIconEngine wget     # The icon of the Engine
# $ __dlIconHost hylea        # The icon of the NAS, or a blank for any other Host
# An Engine without an icon prints its own name.
# Each function takes --reply to write $REPLY instead of printing, which saves a subshell.

# Print the icon of a State, in the color of its verdict
function __dlIconState() {
  setopt local_options err_return

  local flagReply
  zparseopts -E -D -reply=flagReply

  local state="$1"
  icons-load-definitions

  # Running is live, done succeeded, failed and unreachable broke, and queued, ended or cancelled have no verdict
  local color="comment"
  [[ "$state" == "running" ]] && color="yellow"
  [[ "$state" == "done" ]] && color="git-check-success"
  [[ "$state" == "failed" ]] && color="git-check-failure"
  [[ "$state" == "unreachable" ]] && color="git-check-failure"

  # A State without an icon shows its own name
  local icon="${ICONS[dl-state-$state]:-$state}"
  colorize --reply "$icon" "$color"

  [[ ${#flagReply} == 1 ]] && return 0
  print -r -- "$REPLY"
}

# Print the icon of an Engine, or its name when it has no icon
function __dlIconEngine() {
  setopt local_options err_return

  local flagReply
  zparseopts -E -D -reply=flagReply

  local engine="$1"
  icons-load-definitions

  REPLY="${ICONS[dl-engine-$engine]:-$engine}"

  [[ ${#flagReply} == 1 ]] && return 0
  print -r -- "$REPLY"
}

# Print the icon of a Host: the icon of the NAS for hylea, a blank for any other
# The blank has the same width and the same number of color codes as an icon
function __dlIconHost() {
  setopt local_options err_return

  local flagReply
  zparseopts -E -D -reply=flagReply

  local host="$1"
  icons-load-definitions

  local icon=" "
  [[ "$host" == "hylea" ]] && icon="${ICONS[dl-hylea]}"
  colorize --reply "$icon" yellow

  [[ ${#flagReply} == 1 ]] && return 0
  print -r -- "$REPLY"
}
