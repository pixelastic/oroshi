# Write the status of a worker in its status.txt
# Sourced by worker scripts, never called from the shell.
# Usage:
# $ source workerSetStatus.zsh
# $ workerSetStatus "$directory" open          # open, closed or acknowledged
# Each worker has its own file, so concurrent writers never collide.
function workerSetStatus() {
  setopt local_options err_return

  local directory="$1"
  local newStatus="$2"

  # Only the three known statuses are valid
  local validStatuses=(open closed acknowledged)
  if [[ ${validStatuses[(Ie)$newStatus]} -eq 0 ]]; then
    echoerr "workerSetStatus: unknown status: $newStatus"
    return 1
  fi

  print -r -- "$newStatus" >| "$directory/status.txt"
}
