# Print the folders of the tangents of a main session that have a status, one per line
# Sourced by tangent scripts, never called from the shell.
# Usage:
# $ source tangentListByStatus.zsh
# $ tangentListByStatus abc-123 closed   # open, closed or acknowledged
# Prints nothing when no tangent matches.
source "${${(%):-%x}:A:h}/tangentGetDirectory.zsh"

function tangentListByStatus() {
  setopt local_options err_return bare_glob_qual

  local mainSessionId="$1"
  local wantedStatus="$2"

  local sessionDirectory="$(tangentGetDirectory "$mainSessionId")"

  # No session: no tangents to list
  [[ "$sessionDirectory" == "" ]] && return 0

  for statusFile in "$sessionDirectory"/*/status.txt(N); do
    [[ "$(<"$statusFile")" != "$wantedStatus" ]] && continue
    print -r -- "${statusFile:h}"
  done
}
