# Write the status of a tangent in its status.txt
# Sourced by tangent scripts, never called from the shell.
# Usage:
# $ source tangentSetStatus.zsh
# $ tangentSetStatus "$directory" open          # open, closed or acknowledged
# Each tangent has its own file, so concurrent writers never collide.
function tangentSetStatus() {
  setopt local_options err_return

  local directory="$1"
  local newStatus="$2"

  # Only the three known statuses are valid
  local validStatuses=(open closed acknowledged)
  if [[ ${validStatuses[(Ie)$newStatus]} -eq 0 ]]; then
    echoerr "tangentSetStatus: unknown status: $newStatus"
    return 1
  fi

  print -r -- "$newStatus" >| "$directory/status.txt"
}
