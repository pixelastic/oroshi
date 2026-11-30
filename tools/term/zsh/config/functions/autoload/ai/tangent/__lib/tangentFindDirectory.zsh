# Print the state folder of the tangent that has the given session id
# Sourced by tangent scripts, never called from the shell.
# Usage:
# $ source tangentFindDirectory.zsh
# $ tangentFindDirectory abc-123   # $OROSHI_FOLDER_STATE/tangent/<main-session-id>/<slug>
# Searches the session.txt files of all tangents. Fails when none matches.
function tangentFindDirectory() {
  setopt local_options err_return bare_glob_qual

  local sessionId="$1"

  # No session id: nothing to match
  [[ "$sessionId" == "" ]] && return 1

  for sessionFile in "$OROSHI_FOLDER_STATE"/tangent/*/*/session.txt(N); do
    [[ "$(<"$sessionFile")" != "$sessionId" ]] && continue
    print -r -- "${sessionFile:h}"
    return 0
  done

  return 1
}
