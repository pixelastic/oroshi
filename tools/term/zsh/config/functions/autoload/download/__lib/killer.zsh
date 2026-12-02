# Stop the process group of a Download on its host
# Sourced by helpers, never called from the shell. Its functions are private: their names start with __dl.
# Usage:
# $ source killer.zsh
# $ __dlKillerKill local 4242 "https://example.com/file.bin"
# $ __dlKillerKill hylea 4242 "https://example.com/file.bin"
# $ __dlKillerPid hylea 20260101-0930-a1f 1   # Mark the Download cancelled on the host, print its pid when it started
# Fails, and kills nothing, when the pid is gone or its command line does not
# contain the URL: a recycled pid belongs to another command.
# Fails with 255 when the host cannot be reached.
# Every host goes through this function.

source "${${(%):-%x}:A:h}/meta.zsh"
source "${${(%):-%x}:A:h}/host.zsh"
source "${${(%):-%x}:A:h}/launcher.zsh"

# Kill the process group of the pid on the local host
function __dlKillerKillLocal() {
  setopt local_options err_return

  local pid="$1"
  local url="$2"

  # A pid that does not run this URL is never killed
  __dlLaunchIsAlive "$pid" "$url" || return 1

  # The launcher used setsid, so the pid is also the id of the process group
  kill -- "-$pid"
}

# Print the sh script that kills the process group of the pid when its command line contains the URL
function __dlKillerRemoteScript() {
  setopt local_options err_return

  local pid="$1"
  local url="$2"

  echo "[ -r /proc/$pid/cmdline ] || exit 1"
  # A foreground command holds the URL as is
  # A launched command holds it quoted, and the script that launched it holds it quoted twice, inside sh -c
  local patterns="-e ${(qq)url} -e ${(qq)${(qq)url}} -e ${(qq)${${(qq)${(qq)url}}[2,-2]}}"
  print -r -- "tr '\\0' ' ' </proc/$pid/cmdline | grep -qF $patterns || exit 1"
  echo "kill -- -$pid"
}

# Kill the process group of the pid on a remote host
function __dlKillerKillRemote() {
  setopt local_options err_return

  local host="$1"
  local pid="$2"
  local url="$3"

  # The script is built here and runs on the host
  # shellcheck disable=SC2029
  __dlHostSsh "$host" "$(__dlKillerRemoteScript "$pid" "$url")"
}

# Kill the process group of a Download on the given host
function __dlKillerKill() {
  setopt local_options err_return

  local host="$1"
  local pid="$2"
  local url="$3"

  # A remote host is killed through ssh
  if [[ "$host" != "local" ]]; then
    __dlKillerKillRemote "$host" "$pid" "$url"
    return 0
  fi

  __dlKillerKillLocal "$pid" "$url"
}

# Print the sh script that writes the cancelled marker when asked, then prints the pid file of the folder
function __dlKillerPidScript() {
  setopt local_options err_return

  local folder="$1"
  local isMark="$2"

  # The Batch has not created the folder of an item that did not start
  # The marker comes before the pid read, so an item that starts in between shows its pid
  if [[ "$isMark" == "1" ]]; then
    echo "mkdir -p ${(qq)folder} && touch ${(qq)folder}/cancelled"
  fi
  echo "cat ${(qq)folder}/pid 2>/dev/null"
  echo "exit 0"
}

# Print the pid of a Download that has started, written by its Batch in its folder on its host
# Prints nothing when the Download has not started.
# With a mark, the cancelled marker is written first, so the Batch skips a Download it has not started.
# Fails with 255 when the host cannot be reached.
function __dlKillerPid() {
  setopt local_options err_return

  local host="$1"
  local id="$2"
  local isMark="$3"

  # A remote host is read through one ssh call
  if [[ "$host" != "local" ]]; then
    local stateFolder=""
    stateFolder="$(__dlHostStateFolder "$host")" || return 255

    # The script is built here and runs on the host
    # shellcheck disable=SC2029
    __dlHostSsh "$host" "$(__dlKillerPidScript "$stateFolder/$id" "$isMark")"
    return
  fi

  local folder="$(__dlMetaFolder "$id")"
  [[ "$isMark" == "1" ]] && touch "$folder/cancelled"
  [[ -f "$folder/pid" ]] && cat "$folder/pid"
  return 0
}
