# Start commands in the background, in their own process group
# Sourced by helpers, never called from the shell. Its functions are private: their names start with __dl.
# Usage:
# $ source launcher.zsh
# $ __dlLaunchCommand $folder $destination "wget --continue 'https://example.com/file.bin'"
# $ __dlLaunchDetached $folder $destination "wget --continue 'https://example.com/file.bin'"   # 4242
# $ __dlLaunchDetached $folder1 $dest1 $command1 $folder2 $dest2 $command2   # Run in sequence
# $ __dlLaunchOn hylea $folder $destination "wget --continue 'https://example.com/file.bin'"   # 4242, through ssh
# $ __dlLaunchIsAlive 4242 "https://example.com/file.bin"
# Each command runs in its destination, in its own process group. Its output goes
# to <folder>/output.log, its pid to <folder>/pid, and its exit code to
# <folder>/exit-code.txt when it ends. The folder is created. A folder that holds
# a "cancelled" marker is skipped: it gets no pid and no exit code.
# The command is plain sh, with no zsh syntax: the NAS has no zsh when a launch
# starts. A remote launch runs the same command through a prefix (ssh <host>).

source "${${(%):-%x}:A:h}/host.zsh"

# Print the sh script that runs each (folder, destination, command) triple in sequence
function __dlLaunchScript() {
  setopt local_options err_return

  local folder
  local destination
  local command
  for folder destination command in "$@"; do
    echo "mkdir -p ${(qq)folder}"
    # A cancelled marker skips the command
    echo "if [ ! -e ${(qq)folder}/cancelled ]; then"
    # The command gets its own process group and its pid file, so it can stop without the queue
    # There is no job control in sh without a tty, so setsid makes the group
    local subshell="( cd ${(qq)destination} && exec setsid sh -c ${(qq)command} )"
    echo "$subshell >${(qq)folder}/output.log 2>&1 &"
    echo "echo \$! >${(qq)folder}/pid"
    echo "wait \$!"
    echo "echo \$? >${(qq)folder}/exit-code.txt"
    echo "fi"
  done
}

# Print the sh command that starts the script of the triples in the background, and prints its pid
function __dlLaunchCommand() {
  setopt local_options err_return

  local script="$(__dlLaunchScript "$@")"

  # setsid runs in place when sh starts it in the background, so $! is the pid of the script
  echo "nohup setsid sh -c ${(qq)script} >/dev/null 2>&1 </dev/null & echo \$!"
}

# Start the triples in the background, and print the pid of the process
function __dlLaunchDetached() {
  setopt local_options err_return

  local command="$(__dlLaunchCommand "$@")"
  sh -c "$command"
}

# Start the triples on a host, and print the pid of the process
# The remote folder of the output is created by the script, because the NAS has none yet
function __dlLaunchOn() {
  setopt local_options err_return

  local host="$1"
  shift

  # The local host starts the process itself
  if [[ "$host" == "local" ]]; then
    __dlLaunchDetached "$@"
    return 0
  fi

  local command="$(__dlLaunchCommand "$@")"
  __dlHostSsh "$host" "$command"
}

# Succeed if the pid is a live process, and its command line contains the URL
function __dlLaunchIsAlive() {
  setopt local_options err_return

  local pid="$1"
  local url="$2"

  # No such process
  [[ ! -r "/proc/$pid/cmdline" ]] && return 1

  # A reused pid belongs to another command
  # A foreground command holds the URL as is
  # A launched command holds it quoted, and the script that launched it holds it quoted twice, inside sh -c
  local cmdline="$(tr '\0' ' ' <"/proc/$pid/cmdline")"
  [[ "$cmdline" == *"$url"* || "$cmdline" == *"${(qq)url}"* || "$cmdline" == *"${${(qq)${(qq)url}}[2,-2]}"* ]]
}
