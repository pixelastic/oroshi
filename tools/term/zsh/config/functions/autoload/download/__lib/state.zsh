# Bring the meta.json of a Download up to date with its process
# Sourced by helpers, never called from the shell.
# Usage:
# $ source state.zsh
# $ dl-state-refresh 20260101-0930-a1f
# A running Download gets its bytes done. A Download that has ended gets its
# final state frozen, so the next call reads meta.json only.
# A Download whose host does not answer becomes unreachable, with its last known
# numbers, and is read again at the next call.
# - exit code 0: done, any other exit code: failed
# - process gone without exit code: done when the file is complete, failed when
#   it is incomplete, ended when the total or the bytes are unknown

source "${${(%):-%x}:A:h}/meta.zsh"
source "${${(%):-%x}:A:h}/reader.zsh"

function dl-state-refresh() {
  setopt local_options err_return

  local id="$1"

  # A frozen Download costs no process or size check
  local currentState="$(dl-meta-read "$id" state)"
  [[ "$currentState" != "running" && "$currentState" != "unreachable" ]] && return 0

  # A Download that has no pid has not started yet
  [[ "$(dl-meta-read "$id" pid)" == "" ]] && return 0

  # An unreachable host keeps the last known numbers
  local reading=""
  if ! reading="$(dl-reader-read "$(dl-meta-read "$id" host)" "$id")"; then
    dl-meta-set-unreachable "$id"
    return 0
  fi

  local fields=("${(@ps/▮/)reading}")
  local isAlive="${fields[1]}"
  local bytesDone="${fields[2]}"
  local exitCode="${fields[3]}"
  local bytesTotal="$(dl-meta-read "$id" bytesTotal)"

  # The exit code is the verdict of the process
  if [[ "$exitCode" != "" ]]; then
    local exitState="done"
    [[ "$exitCode" != "0" ]] && exitState="failed"
    dl-meta-freeze "$id" "$exitState" "$bytesDone"
    return 0
  fi

  # The process still runs
  if [[ "$isAlive" == "1" ]]; then
    dl-meta-set-progress "$id" "$bytesDone"
    return 0
  fi

  # The process is gone without a verdict, so the file size is the only clue
  local state="ended"
  if [[ "$bytesTotal" != "" && "$bytesDone" != "" ]]; then
    state="failed"
    (( bytesDone >= bytesTotal )) && state="done"
  fi
  dl-meta-freeze "$id" "$state" "$bytesDone"
}
