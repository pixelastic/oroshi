# Stop the process group of a Download on its host
# Sourced by helpers, never called from the shell.
# Usage:
# $ source killer.zsh
# $ dl-killer-kill local 4242 "https://example.com/file.bin"
# Fails, and kills nothing, when the pid is gone or its command line does not
# contain the URL: a recycled pid belongs to another command.
# Fails when the host cannot be reached.
# Every host goes through this function, so a remote killer plugs in here.

source "${${(%):-%x}:A:h}/launcher.zsh"

# Kill the process group of the pid on the local host
function dl-killer-kill-local() {
  setopt local_options err_return

  local pid="$1"
  local url="$2"

  # A pid that does not run this URL is never killed
  dl-launch-is-alive "$pid" "$url" || return 1

  # The launcher used setsid, so the pid is also the id of the process group
  kill -- "-$pid"
}

# Kill the process group of a Download on the given host
function dl-killer-kill() {
  setopt local_options err_return

  local host="$1"
  local pid="$2"
  local url="$3"

  # Only the local host has a killer for now
  [[ "$host" != "local" ]] && return 1

  dl-killer-kill-local "$pid" "$url"
}
