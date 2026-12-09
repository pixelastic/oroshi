# Print the absolute path of a Claude session directory
# Source it, do not call it from the shell.
# Usage:
# $ source "$OROSHI_ROOT/tools/ai/claude/config/__lib/sessionDirectory.zsh"
# $ sessionDirectory abc-123   # $OROSHI_FOLDER_CACHE/claude/sessions/abc-123
# Prints nothing without a session id. Does not create the directory.
function sessionDirectory() {
  local sessionId="$1"

  # No session: no session directory
  [[ "$sessionId" == "" ]] && return 0

  print -r -- "${OROSHI_FOLDER_CACHE}/claude/sessions/${sessionId}"
}
