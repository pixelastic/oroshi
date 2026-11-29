# Turn a State or an Engine into the icon that dl-list shows
# Sourced by helpers, never called from the shell.
# Usage:
# $ source icon.zsh
# $ dl-icon-state running      # The colored icon of the State
# $ dl-icon-engine wget        # The icon of the Engine
# An Engine without an icon prints its own name.

# Print the icon of a State, in the color of its verdict
function dl-icon-state() {
  setopt local_options err_return

  local state="$1"
  icons-load-definitions

  # Running is live, done succeeded, failed and unreachable broke, and ended or cancelled have no verdict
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
function dl-icon-engine() {
  setopt local_options err_return

  local engine="$1"
  icons-load-definitions

  echo "${ICONS[dl-engine-$engine]:-$engine}"
}
