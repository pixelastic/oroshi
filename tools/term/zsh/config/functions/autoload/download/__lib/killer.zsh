# Stop the process group of a Download on its host
# Sourced by helpers, never called from the shell.
# Usage:
# $ source killer.zsh
# $ __dlKillerKill local 4242 "https://example.com/file.bin"
# $ __dlKillerKill hylea 4242 "https://example.com/file.bin"
# Fails, and kills nothing, when the pid is gone or its command line does not
# contain the URL: a recycled pid belongs to another command.
# Fails with 255 when the host cannot be reached.
# Every host goes through this function.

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
