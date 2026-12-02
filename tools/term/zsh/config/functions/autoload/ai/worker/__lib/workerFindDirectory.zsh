# Print the state folder of the worker that has the given session id
# Sourced by worker scripts, never called from the shell.
# Usage:
# $ source workerFindDirectory.zsh
# $ workerFindDirectory abc-123   # $OROSHI_FOLDER_STATE/worker/<main-session-id>/<slug>
# Looks for the session-<id> marker file in all workers. Fails when none matches.
function workerFindDirectory() {
  setopt local_options err_return bare_glob_qual

  local sessionId="$1"

  # No session id: nothing to match
  [[ "$sessionId" == "" ]] && return 1

  local markers=("$OROSHI_FOLDER_STATE"/worker/*/*/session-${sessionId}(N[1]))
  # No marker file: no worker has this session id
  [[ "${#markers}" == 0 ]] && return 1

  print -r -- "${markers[1]:h}"
}
