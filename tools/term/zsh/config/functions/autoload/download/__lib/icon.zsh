# Turn a State or an Engine into the icon that dl-list shows
# Sourced by helpers, never called from the shell. Its functions are private: their names start with __dl.
# Usage:
# $ source icon.zsh
# $ __dlIconState running   # The colored icon of the State (queued, running, done, failed, ended, cancelled, unreachable)
# $ __dlIconEngine wget     # The icon of the Engine
# An Engine without an icon prints its own name.

# Print the icon of a State, in the color of its verdict
function __dlIconState() {
  setopt local_options err_return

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
  colorize "$icon" "$color"
}

# Print the icon of an Engine, or its name when it has no icon
function __dlIconEngine() {
  setopt local_options err_return

  local engine="$1"
  icons-load-definitions

  echo "${ICONS[dl-engine-$engine]:-$engine}"
}
