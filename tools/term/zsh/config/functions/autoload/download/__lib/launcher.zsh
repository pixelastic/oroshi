# Start commands in the background, in their own process group
# Sourced by helpers, never called from the shell.
# Usage:
# $ source launcher.zsh
# $ dl-launch-command $folder $destination "wget --continue 'https://example.com/file.bin'"
# $ dl-launch-detached $folder $destination "wget --continue 'https://example.com/file.bin'"   # 4242
# $ dl-launch-detached $folder1 $dest1 $command1 $folder2 $dest2 $command2   # Run in sequence
# $ dl-launch-on hylea $folder $destination "wget --continue 'https://example.com/file.bin'"   # 4242, through ssh
# $ dl-launch-is-alive 4242 "https://example.com/file.bin"
# Each command runs in its destination. Its output goes to <folder>/output.log,
# and its exit code to <folder>/exit-code.txt when it ends. The folder is created.
# The command is plain sh, with no zsh syntax: the NAS has no zsh when a launch
# starts. A remote launch runs the same command through a prefix (ssh <host>).

source "${${(%):-%x}:A:h}/host.zsh"

# Print the sh script that runs each (folder, destination, command) triple in sequence
function dl-launch-script() {
  setopt local_options err_return

  local folder
  local destination
  local command
  for folder destination command in "$@"; do
    echo "mkdir -p ${(qq)folder}"
    echo "( cd ${(qq)destination} && $command ) >${(qq)folder}/output.log 2>&1"
    echo "echo \$? >${(qq)folder}/exit-code.txt"
  done
}

# Print the sh command that starts the script of the triples in the background, and prints its pid
function dl-launch-command() {
  setopt local_options err_return

  local script="$(dl-launch-script "$@")"

  # setsid runs in place when sh starts it in the background, so $! is the pid of the script
  echo "nohup setsid sh -c ${(qq)script} >/dev/null 2>&1 </dev/null & echo \$!"
}

# Start the triples in the background, and print the pid of the process
function dl-launch-detached() {
  setopt local_options err_return

  local command="$(dl-launch-command "$@")"
  sh -c "$command"
}

# Start the triples on a host, and print the pid of the process
# The remote folder of the output is created by the script, because the NAS has none yet
function dl-launch-on() {
  setopt local_options err_return

  local host="$1"
  shift

  # The local host starts the process itself
  if [[ "$host" == "local" ]]; then
    dl-launch-detached "$@"
    return 0
  fi

  local command="$(dl-launch-command "$@")"
  dl-host-ssh "$host" "$command"
}

# Succeed if the pid is a live process, and its command line contains the URL
function dl-launch-is-alive() {
  setopt local_options err_return

  local pid="$1"
  local url="$2"

  # No such process
  [[ ! -r "/proc/$pid/cmdline" ]] && return 1

  # A reused pid belongs to another command
  # A launched script holds the URL in its quoted form, a foreground command holds it as is
  local cmdline="$(tr '\0' ' ' <"/proc/$pid/cmdline")"
  [[ "$cmdline" == *"$url"* || "$cmdline" == *"${(qq)url}"* ]]
}
