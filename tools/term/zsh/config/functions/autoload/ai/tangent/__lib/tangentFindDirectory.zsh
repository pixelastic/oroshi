# Print the state folder of the tangent that has the given session id
# Sourced by tangent scripts, never called from the shell.
# Usage:
# $ source tangentFindDirectory.zsh
# $ tangentFindDirectory abc-123   # $OROSHI_FOLDER_STATE/tangent/<main-session-id>/<slug>
# Looks for the session-<id> marker file in all tangents. Fails when none matches.
function tangentFindDirectory() {
  setopt local_options err_return bare_glob_qual

  local sessionId="$1"

  # No session id: nothing to match
  [[ "$sessionId" == "" ]] && return 1

  local markers=("$OROSHI_FOLDER_STATE"/tangent/*/*/session-${sessionId}(N[1]))
  # No marker file: no tangent has this session id
  [[ "${#markers}" == 0 ]] && return 1

  print -r -- "${markers[1]:h}"
}
