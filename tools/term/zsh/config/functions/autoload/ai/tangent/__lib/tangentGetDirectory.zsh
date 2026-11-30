# Print the state folder of a main session, or of one of its tangents
# Sourced by tangent scripts and the statusline segment, never called from the shell.
# Usage:
# $ source tangentGetDirectory.zsh
# $ tangentGetDirectory abc-123          # $OROSHI_FOLDER_STATE/tangent/abc-123
# $ tangentGetDirectory abc-123 naming   # $OROSHI_FOLDER_STATE/tangent/abc-123/naming
# Does not create the folder
function tangentGetDirectory() {
  setopt local_options err_return

  local mainSessionId="$1"
  local slug="$2"

  # No main session: no folder
  [[ "$mainSessionId" == "" ]] && return 1

  local directory="$OROSHI_FOLDER_STATE/tangent/$mainSessionId"
  [[ "$slug" != "" ]] && directory+="/$slug"

  print -r -- "$directory"
}
