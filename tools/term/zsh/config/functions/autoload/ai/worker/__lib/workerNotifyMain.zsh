# Tell the main session of a worker to run /worker-update, when it is free to listen
# Sourced by worker scripts, never called from the shell.
# Usage:
# $ source workerNotifyMain.zsh
# $ workerNotifyMain "$directory"   # Reads the main window id in $directory/window.txt
# Sends nothing when the window is gone, busy or on a multiple-choice dialog.

# Succeed only when the main window shows its input prompt, empty or not
# Fails on a missing window, a busy session or a multiple-choice dialog
function workerMainIsIdle() {
  local windowId="$1"
  [[ "$windowId" == "" ]] && return 1

  # A gone window prints nothing, which counts as not idle
  local text="$(kitty-window-text "$windowId" 2>/dev/null)"
  [[ "$text" == "" ]] && return 1

  # A generating session shows the input box too, but also an interrupt hint
  [[ "$text" == *"esc to interrupt"* ]] && return 1

  # The input line is the last one that starts with the prompt mark
  # Its content does not matter: typed text and the dim suggestion both look like text
  local lines=(${(f)text})
  local promptIndex=${lines[(I)❯*]}
  [[ $promptIndex -eq 0 ]] && return 1

  # The input box closes with a rule right under the input line
  # A multiple-choice dialog also uses the mark, but its options follow with no rule
  [[ "${lines[promptIndex+1]}" == ─* ]]
}

function workerNotifyMain() {
  local directory="$1"

  local mainWindowId=""
  [[ -f "$directory/window.txt" ]] && mainWindowId="$(<"$directory/window.txt")"

  # Do not answer a dialog or interrupt a busy session
  workerMainIsIdle "$mainWindowId" || return 0

  kitty-window-send-text "$mainWindowId" '/worker-update'
  # Claude Code ignores an Enter that arrives in the same burst as the text
  sleep 0.50
  kitty-window-send-text "$mainWindowId" '\r'
}
