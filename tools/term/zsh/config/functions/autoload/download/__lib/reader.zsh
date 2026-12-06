# Read the dynamic state of a Download on its host
# Sourced by helpers, never called from the shell. Its functions are private: their names start with __dl.
# Usage:
# $ source reader.zsh
# $ __dlReaderRead local 20260101-0930-a1f    # 1▮512▮▮1
# $ __dlReaderPrefetch 20260101-0930-a1f 20260101-0930-b2e   # One ssh call per remote host
# Prints: alive▮bytesDone▮exitCode▮started
# Alive is 1 when the process of the Download runs, bytes done is empty when the
# engine cannot tell, and the exit code is empty until the Download ends.
# Started is 1 once the Batch reached the Download, which then has a pid file.
# The process of a started Download is the one of its pid file. Before that, it
# is the pid of its meta.json.
# Fails when the host cannot be read.
# A remote Download is read from the prefetch, which asks the host once for all
# its running Downloads. Without a prefetch, the Download is read alone.

source "${${(%):-%x}:A:h}/meta.zsh"
source "${${(%):-%x}:A:h}/host.zsh"
source "${${(%):-%x}:A:h}/launcher.zsh"
source "${${(%):-%x}:A:h}/engine-wget.zsh"
source "${${(%):-%x}:A:h}/engine-scribd.zsh"
source "${${(%):-%x}:A:h}/engine-youtube.zsh"
source "${${(%):-%x}:A:h}/engine-anyflip.zsh"

# The readings of the last prefetch by id, and the hosts that did not answer
typeset -gA DL_READINGS
typeset -gA DL_UNREACHABLE

# Print the process, the bytes and the exit code of a Download on the local host
function __dlReaderReadLocal() {
  setopt local_options err_return

  local id="$1"
  local folder="$(__dlMetaFolder "$id")"
  local engine="$(__dlMetaRead "$id" engine)"

  # The Batch writes the pid file when it starts the Download, so it holds the process of the Download alone
  local isStarted=0
  local pid="$(__dlMetaRead "$id" pid)"
  if [[ -f "$folder/pid" ]]; then
    isStarted=1
    pid="$(<"$folder/pid")"
  fi

  local isAlive=0
  __dlLaunchIsAlive "$pid" "$(__dlMetaRead "$id" source)" && isAlive=1

  # An engine without a progress adapter reports an unknown size
  local bytesDone=""
  local destination="$(__dlMetaRead "$id" destination)"
  local title="$(__dlMetaRead "$id" title)"
  local progressFunction="__dlEngine${(C)engine}Progress"
  (( $+functions[$progressFunction] )) && bytesDone="$($progressFunction "$destination" "$title")"

  # The file exists only when the process has ended
  local exitCode=""
  [[ -f "$folder/exit-code.txt" ]] && exitCode="$(<"$folder/exit-code.txt")"

  echo "${isAlive}▮${bytesDone}▮${exitCode}▮${isStarted}"
}

# Print the sh script that reports each Download on its host, one line per Download
# Each line is: id▮alive▮bytesDone▮exitCode▮started
# The script is plain sh, and only reads: a size check, a process check, the exit code file, the pid file
# The process of a started Download is the one of its pid file. Before that, it is the Batch.
function __dlReaderRemoteScript() {
  setopt local_options err_return

  local stateFolder="$1"
  shift

  cat <<'SCRIPT'
check() {
  pid=$2
  started=0
  if [ -f "$6/pid" ]; then started=1; pid=$(cat "$6/pid"); fi
  alive=0
  if [ -r "/proc/$pid/cmdline" ] && tr '\0' ' ' <"/proc/$pid/cmdline" | grep --quiet --fixed-strings --regexp "$3" --regexp "$7" --regexp "$8"; then alive=1; fi
  bytes=0
  [ -f "$4/$5" ] && bytes=$(wc --bytes <"$4/$5" | tr --delete ' ')
  code=
  [ -f "$6/exit-code.txt" ] && code=$(cat "$6/exit-code.txt")
  echo "$1▮$alive▮$bytes▮$code▮$started"
}
SCRIPT

  local id
  for id in "$@"; do
    echo "check" \
      "${(qq)id}" \
      "${(qq)$(__dlMetaRead "$id" pid)}" \
      "${(qq)$(__dlMetaRead "$id" source)}" \
      "${(qq)$(__dlMetaRead "$id" destination)}" \
      "${(qq)$(__dlMetaRead "$id" title)}" \
      "${(qq)stateFolder}/$id" \
      "${(qq)${(qq)$(__dlMetaRead "$id" source)}}" \
      "${(qq)${${(qq)${(qq)$(__dlMetaRead "$id" source)}}[2,-2]}}"
  done
}

# Ask a host for all the given Downloads in one ssh call, and keep their readings
function __dlReaderPrefetchHost() {
  setopt local_options err_return

  local host="$1"
  shift

  # A host that cannot tell its state folder cannot be read
  local stateFolder=""
  stateFolder="$(__dlHostStateFolder "$host")" || return 1

  local script="$(__dlReaderRemoteScript "$stateFolder" "$@")"
  local answer=""
  # The script is meant to run on the host, so it expands here on purpose
  # shellcheck disable=SC2029
  # A host that does not answer is unreachable
  answer="$(__dlHostSsh "$host" "$script")" || return 1

  local line
  for line in ${(f)answer}; do
    local fields=("${(@ps/▮/)line}")
    DL_READINGS[${fields[1]}]="${fields[2]}▮${fields[3]}▮${fields[4]}▮${fields[5]}"
  done
}

# Read all the running remote Downloads, one ssh call for each host
function __dlReaderPrefetch() {
  setopt local_options err_return

  DL_READINGS=()
  DL_UNREACHABLE=()

  local id
  local host
  local hosts=()
  local remoteIds=()
  for id in "$@"; do
    host="$(__dlMetaRead "$id" host)"
    local currentState="$(__dlMetaRead "$id" state)"

    # A frozen Download, a local one, and one that has not started are not read from a host
    [[ "$host" == "local" || "$(__dlMetaRead "$id" pid)" == "" ]] && continue
    [[ "$currentState" != "queued" && "$currentState" != "running" && "$currentState" != "unreachable" ]] && continue

    hosts+=("$host")
    remoteIds+=("$id")
  done

  for host in ${(u)hosts}; do
    local hostIds=()
    for id in "${remoteIds[@]}"; do
      [[ "$(__dlMetaRead "$id" host)" == "$host" ]] && hostIds+=("$id")
    done
    __dlReaderPrefetchHost "$host" "${hostIds[@]}" || DL_UNREACHABLE[$host]=1
  done
}

# Print the reading of a remote Download from the prefetch, or read it alone
function __dlReaderReadRemote() {
  setopt local_options err_return

  local host="$1"
  local id="$2"

  # The prefetch already found that the host does not answer
  [[ "${DL_UNREACHABLE[$host]:-}" != "" ]] && return 1

  # Without a prefetch, the Download is read alone
  if [[ "${DL_READINGS[$id]:-}" == "" ]]; then
    __dlReaderPrefetchHost "$host" "$id" || return 1
  fi

  echo "${DL_READINGS[$id]}"
}

# Print the state of a Download read on the given host
function __dlReaderRead() {
  setopt local_options err_return

  local host="$1"
  local id="$2"

  # A remote host is read through ssh
  if [[ "$host" != "local" ]]; then
    __dlReaderReadRemote "$host" "$id"
    return 0
  fi

  __dlReaderReadLocal "$id"
}
