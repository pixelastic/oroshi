# Print the folders of the workers of a main session that have a status, one per line
# Sourced by worker scripts, never called from the shell.
# Usage:
# $ source workerListByStatus.zsh
# $ workerListByStatus abc-123 closed   # open, closed or acknowledged
# Prints nothing when no worker matches.
source "${${(%):-%x}:A:h}/workerGetDirectory.zsh"

function workerListByStatus() {
  setopt local_options err_return bare_glob_qual

  local mainSessionId="$1"
  local wantedStatus="$2"

  local sessionDirectory="$(workerGetDirectory "$mainSessionId")"

  # No session: no workers to list
  [[ "$sessionDirectory" == "" ]] && return 0

  for statusFile in "$sessionDirectory"/*/status.txt(N); do
    [[ "$(<"$statusFile")" != "$wantedStatus" ]] && continue
    print -r -- "${statusFile:h}"
  done
}
