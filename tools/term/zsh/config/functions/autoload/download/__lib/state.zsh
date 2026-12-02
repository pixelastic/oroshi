# Bring the meta.json of a Download up to date with its process
# Sourced by helpers, never called from the shell. Its functions are private: their names start with __dl.
# Usage:
# $ source state.zsh
# $ __dlStateRefresh 20260101-0930-a1f
# A running Download gets its bytes done. A Download that has ended gets its
# final state frozen, so the next call reads meta.json only.
# A Download whose host does not answer becomes unreachable, with its last known
# numbers, and is read again at the next call.
# A queued Download stays queued until its Batch starts it, then it runs and its
# engine probes its title and total once. When its Batch is gone before that, it
# failed.
# - exit code 0: done, any other exit code: failed
# - process gone without exit code: done when the file is complete, failed when
#   it is incomplete, ended when the total or the bytes are unknown

source "${${(%):-%x}:A:h}/meta.zsh"
source "${${(%):-%x}:A:h}/reader.zsh"

# Store the title and the total that the probe of the engine finds, on the laptop
# An engine without a probe, or a probe that fails, keeps the basename of the URL
function __dlStateProbe() {
  setopt local_options err_return

  local id="$1"
  local engine="$(__dlMetaRead "$id" engine)"
  local probeFunction="__dlEngine${(C)engine}Probe"

  # Only the engines with a probe know the title and the size
  (( ! $+functions[$probeFunction] )) && return 0

  local probe=""
  probe="$($probeFunction "$(__dlMetaRead "$id" source)")" || return 0

  local fields=("${(@ps/▮/)probe}")
  __dlMetaSetProbe "$id" "${fields[1]}" "${fields[2]}"
}

# The refresh moves a queued Download to running once its Batch starts it, and freezes a Download whose process ended
function __dlStateRefresh() {
  setopt local_options err_return

  local id="$1"

  # A frozen Download costs no process or size check
  local currentState="$(__dlMetaRead "$id" state)"
  [[ "$currentState" != "running" && "$currentState" != "queued" && "$currentState" != "unreachable" ]] && return 0

  # A Download that has no pid has not started yet, nor has the Batch that runs a queued one
  [[ "$(__dlMetaRead "$id" pid)" == "" ]] && return 0

  # An unreachable host keeps the last known numbers
  local reading=""
  if ! reading="$(__dlReaderRead "$(__dlMetaRead "$id" host)" "$id")"; then
    __dlMetaSetUnreachable "$id"
    return 0
  fi

  local fields=("${(@ps/▮/)reading}")
  local isAlive="${fields[1]}"
  local bytesDone="${fields[2]}"
  local exitCode="${fields[3]}"
  local isStarted="${fields[4]}"

  # A queued Download waits until its Batch starts it
  if [[ "$currentState" == "queued" && "$isStarted" != "1" ]]; then
    # A Batch that is gone never starts it
    [[ "$isAlive" != "1" ]] && __dlMetaFreeze "$id" failed
    return 0
  fi

  # A queued Download that just started is probed once, before its first progress
  [[ "$currentState" == "queued" ]] && __dlStateProbe "$id"
  local bytesTotal="$(__dlMetaRead "$id" bytesTotal)"

  # The exit code is the verdict of the process
  if [[ "$exitCode" != "" ]]; then
    local exitState="done"
    [[ "$exitCode" != "0" ]] && exitState="failed"
    __dlMetaFreeze "$id" "$exitState" "$bytesDone"
    return 0
  fi

  # The process still runs
  if [[ "$isAlive" == "1" ]]; then
    __dlMetaSetProgress "$id" "$bytesDone"
    return 0
  fi

  # The process is gone without a verdict, so the file size is the only clue
  local state="ended"
  if [[ "$bytesTotal" != "" && "$bytesDone" != "" ]]; then
    state="failed"
    (( bytesDone >= bytesTotal )) && state="done"
  fi
  __dlMetaFreeze "$id" "$state" "$bytesDone"
}
