# Print the state folder of a main session, or of one of its workers
# Sourced by worker scripts, never called from the shell.
# Usage:
# $ source workerGetDirectory.zsh
# $ workerGetDirectory abc-123          # $OROSHI_FOLDER_STATE/worker/abc-123
# $ workerGetDirectory abc-123 naming   # $OROSHI_FOLDER_STATE/worker/abc-123/naming
# Does not create the folder
function workerGetDirectory() {
  setopt local_options err_return

  local mainSessionId="$1"
  local slug="$2"

  # No main session: no folder
  [[ "$mainSessionId" == "" ]] && return 1

  local directory="$OROSHI_FOLDER_STATE/worker/$mainSessionId"
  [[ "$slug" != "" ]] && directory+="/$slug"

  print -r -- "$directory"
}
