# Run Downloads in one background process per host
# Sourced by helpers, never called from the shell. Its functions are private: their names start with __dl.
# Usage:
# $ source detach.zsh
# $ __dlDetach 20260101-0930-a1f 20260101-0930-b2e
# The Downloads must exist (see __dlMetaCreate). The Downloads of a host run in
# sequence, each in its destination, with its engine. The pid of the process, which is
# the pid of the Batch, goes to each meta.json. The pid of each Download goes to the pid file
# of its folder, when its turn comes.
# A Download of a remote host runs through ssh, and its output.log and exit-code.txt
# stay on that host.

source "${${(%):-%x}:A:h}/meta.zsh"
source "${${(%):-%x}:A:h}/host.zsh"
source "${${(%):-%x}:A:h}/launcher.zsh"
source "${${(%):-%x}:A:h}/engine-wget.zsh"
source "${${(%):-%x}:A:h}/engine-scribd.zsh"
source "${${(%):-%x}:A:h}/engine-youtube.zsh"
source "${${(%):-%x}:A:h}/engine-anyflip.zsh"

# Print the folder of a Download on its host
function __dlDetachFolder() {
  setopt local_options err_return

  local host="$1"
  local id="$2"

  # A local Download keeps its output next to its meta.json
  if [[ "$host" == "local" ]]; then
    __dlMetaFolder "$id"
    return 0
  fi

  echo "$(__dlHostStateFolder "$host")/$id"
}

# Print the sh command that runs the engine, then moves the files of the work folder into the destination
# A failed move exits non-zero, and its message in the log says where the files stay
function __dlDetachMoveCommand() {
  setopt local_options err_return

  local command="$1"
  local workFolder="$2"
  local destination="$3"

  local message="Move failed, the files stay in $workFolder"
  local report="echo ${(qq)message} 1>&2; false"
  echo "$command && { if ! mv -- ./* ${(qq)destination}/; then $report; fi; }"
}

# Start the Downloads in one process per host, and store its pid in their meta.json
function __dlDetach() {
  setopt local_options err_return

  local id
  local hosts=()
  for id in "$@"; do
    hosts+=("$(__dlMetaRead "$id" host)")
  done

  local host
  for host in ${(u)hosts}; do
    local hostIds=()
    local triples=()
    for id in "$@"; do
      # The Downloads of another host go in their own process
      [[ "$(__dlMetaRead "$id" host)" != "$host" ]] && continue

      local engine="$(__dlMetaRead "$id" engine)"
      local url="$(__dlMetaRead "$id" source)"
      local folder="$(__dlDetachFolder "$host" "$id")"
      local destination="$(__dlMetaRead "$id" destination)"
      local workFolder="$(__dlMetaRead "$id" workFolder)"
      local command="$(__dlEngine${(C)engine}Command "$url")"

      # A Download with a work folder runs there, then moves its files to its destination
      if [[ "$workFolder" != "" ]]; then
        command="$(__dlDetachMoveCommand "$command" "$workFolder" "$destination")"
        destination="$workFolder"
      fi

      hostIds+=("$id")
      triples+=("$folder" "$destination" "$command")
    done

    local pid="$(__dlLaunchOn "$host" "${triples[@]}")"

    # A launch that prints no pid did not start
    [[ "$pid" == "" ]] && return 1

    for id in "${hostIds[@]}"; do
      __dlMetaSetPid "$id" "$pid"
    done
  done
}
