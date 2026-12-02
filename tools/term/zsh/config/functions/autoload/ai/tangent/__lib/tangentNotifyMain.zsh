# Tell the main session of a tangent to run /tangent-update, when it is free to listen
# Sourced by tangent scripts, never called from the shell.
# Usage:
# $ source tangentNotifyMain.zsh
# $ tangentNotifyMain "$directory"   # Reads the main window id in $directory/window.txt
# Sends nothing when the window is gone or on a multiple-choice dialog.

# Succeed only when the main window shows its input prompt, empty or not
# Fails on a missing window or a multiple-choice dialog
function tangentMainIsIdle() {
  local windowId="$1"
  [[ "$windowId" == "" ]] && return 1

  # A gone window prints nothing, which counts as not idle
  local text="$(kitty-window-text "$windowId" 2>/dev/null)"
  [[ "$text" == "" ]] && return 1

  # The input line is the last one that starts with the prompt mark
  # Its content does not matter: typed text and the dim suggestion both look like text
  local lines=(${(f)text})
  local promptIndex=${lines[(I)❯*]}
  [[ $promptIndex -eq 0 ]] && return 1

  # The input box closes with a rule right under the input line
  # A multiple-choice dialog also uses the mark, but its options follow with no rule
  [[ "${lines[promptIndex+1]}" == ─* ]]
}

function tangentNotifyMain() {
  local directory="$1"

  local mainWindowId=""
  [[ -f "$directory/window.txt" ]] && mainWindowId="$(<"$directory/window.txt")"

  # Do not answer a dialog
  tangentMainIsIdle "$mainWindowId" || return 0

  kitty-window-send-text "$mainWindowId" '/tangent-update'
  # Claude Code ignores an Enter that arrives in the same burst as the text
  sleep 0.50
  kitty-window-send-text "$mainWindowId" '\r'
}
