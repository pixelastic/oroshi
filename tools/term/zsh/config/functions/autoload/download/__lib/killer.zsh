# Stop the process group of a Download on its host
# Sourced by helpers, never called from the shell.
# Usage:
# $ source killer.zsh
# $ dl-killer-kill local 4242 "https://example.com/file.bin"
# $ dl-killer-kill hylea 4242 "https://example.com/file.bin"
# Fails, and kills nothing, when the pid is gone or its command line does not
# contain the URL: a recycled pid belongs to another command.
# Fails with 255 when the host cannot be reached.
# Every host goes through this function.

source "${${(%):-%x}:A:h}/host.zsh"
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

# Print the sh script that kills the process group of the pid when its command line contains the URL
function dl-killer-remote-script() {
  setopt local_options err_return

  local pid="$1"
  local url="$2"

  echo "[ -r /proc/$pid/cmdline ] || exit 1"
  # A launched script holds the URL in its quoted form, a foreground command holds it as is
  local patterns="-e ${(qq)url} -e ${(qq)${(qq)url}}"
  print -r -- "tr '\\0' ' ' </proc/$pid/cmdline | grep -qF $patterns || exit 1"
  echo "kill -- -$pid"
}

# Kill the process group of the pid on a remote host
function dl-killer-kill-remote() {
  setopt local_options err_return

  local host="$1"
  local pid="$2"
  local url="$3"

  # The script is built here and runs on the host
  # shellcheck disable=SC2029
  dl-host-ssh "$host" "$(dl-killer-remote-script "$pid" "$url")"
}

# Kill the process group of a Download on the given host
function dl-killer-kill() {
  setopt local_options err_return

  local host="$1"
  local pid="$2"
  local url="$3"

  # A remote host is killed through ssh
  if [[ "$host" != "local" ]]; then
    dl-killer-kill-remote "$host" "$pid" "$url"
    return 0
  fi

  dl-killer-kill-local "$pid" "$url"
}
