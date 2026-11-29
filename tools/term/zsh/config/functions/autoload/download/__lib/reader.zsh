# Read the dynamic state of a Download on its host
# Sourced by helpers, never called from the shell.
# Usage:
# $ source reader.zsh
# $ dl-reader-read local 20260101-0930-a1f    # 1▮512▮
# $ dl-reader-prefetch 20260101-0930-a1f 20260101-0930-b2e   # One ssh call per remote host
# Prints: alive▮bytesDone▮exitCode
# Alive is 1 when the process of the Download runs, bytes done is empty when the
# engine cannot tell, and the exit code is empty until the Download ends.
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
function dl-reader-read-local() {
  setopt local_options err_return

  local id="$1"
  local folder="$(dl-meta-folder "$id")"
  local engine="$(dl-meta-read "$id" engine)"

  local isAlive=0
  dl-launch-is-alive "$(dl-meta-read "$id" pid)" "$(dl-meta-read "$id" source)" && isAlive=1

  # An engine without a progress adapter reports an unknown size
  local bytesDone=""
  local destination="$(dl-meta-read "$id" destination)"
  local title="$(dl-meta-read "$id" title)"
  local progressFunction="dl-engine-$engine-progress"
  (( $+functions[$progressFunction] )) && bytesDone="$($progressFunction "$destination" "$title")"

  # The file exists only when the process has ended
  local exitCode=""
  [[ -f "$folder/exit-code.txt" ]] && exitCode="$(<"$folder/exit-code.txt")"

  echo "${isAlive}▮${bytesDone}▮${exitCode}"
}

# Print the sh script that reports each Download on its host, one line per Download
# Each line is: id▮alive▮bytesDone▮exitCode
# The script is plain sh, and only reads: a size check, a process check, the exit code file
function dl-reader-remote-script() {
  setopt local_options err_return

  local stateFolder="$1"
  shift

  cat <<'SCRIPT'
check() {
  alive=0
  if [ -r "/proc/$2/cmdline" ] && tr '\0' ' ' <"/proc/$2/cmdline" | grep -qF -e "$3" -e "$7"; then alive=1; fi
  bytes=0
  [ -f "$4/$5" ] && bytes=$(wc -c <"$4/$5" | tr -d ' ')
  code=
  [ -f "$6/exit-code.txt" ] && code=$(cat "$6/exit-code.txt")
  echo "$1▮$alive▮$bytes▮$code"
}
SCRIPT

  local id
  for id in "$@"; do
    echo "check" \
      "${(qq)id}" \
      "${(qq)$(dl-meta-read "$id" pid)}" \
      "${(qq)$(dl-meta-read "$id" source)}" \
      "${(qq)$(dl-meta-read "$id" destination)}" \
      "${(qq)$(dl-meta-read "$id" title)}" \
      "${(qq)stateFolder}/$id" \
      "${(qq)${(qq)$(dl-meta-read "$id" source)}}"
  done
}

# Ask a host for all the given Downloads in one ssh call, and keep their readings
function dl-reader-prefetch-host() {
  setopt local_options err_return

  local host="$1"
  shift

  # A host that cannot tell its state folder cannot be read
  local stateFolder=""
  stateFolder="$(dl-host-state-folder "$host")" || return 1

  local script="$(dl-reader-remote-script "$stateFolder" "$@")"
  local answer=""
  # The script is meant to run on the host, so it expands here on purpose
  # shellcheck disable=SC2029
  # A host that does not answer is unreachable
  answer="$(dl-host-ssh "$host" "$script")" || return 1

  local line
  for line in ${(f)answer}; do
    local fields=("${(@ps/▮/)line}")
    DL_READINGS[${fields[1]}]="${fields[2]}▮${fields[3]}▮${fields[4]}"
  done
}

# Read all the running remote Downloads, one ssh call for each host
function dl-reader-prefetch() {
  setopt local_options err_return

  DL_READINGS=()
  DL_UNREACHABLE=()

  local id
  local host
  local hosts=()
  local remoteIds=()
  for id in "$@"; do
    host="$(dl-meta-read "$id" host)"
    local currentState="$(dl-meta-read "$id" state)"

    # A frozen Download, a local one, and one that has not started are not read from a host
    [[ "$host" == "local" || "$(dl-meta-read "$id" pid)" == "" ]] && continue
    [[ "$currentState" != "running" && "$currentState" != "unreachable" ]] && continue

    hosts+=("$host")
    remoteIds+=("$id")
  done

  for host in ${(u)hosts}; do
    local hostIds=()
    for id in "${remoteIds[@]}"; do
      [[ "$(dl-meta-read "$id" host)" == "$host" ]] && hostIds+=("$id")
    done
    dl-reader-prefetch-host "$host" "${hostIds[@]}" || DL_UNREACHABLE[$host]=1
  done
}

# Print the reading of a remote Download from the prefetch, or read it alone
function dl-reader-read-remote() {
  setopt local_options err_return

  local host="$1"
  local id="$2"

  # The prefetch already found that the host does not answer
  [[ "${DL_UNREACHABLE[$host]:-}" != "" ]] && return 1

  # Without a prefetch, the Download is read alone
  if [[ "${DL_READINGS[$id]:-}" == "" ]]; then
    dl-reader-prefetch-host "$host" "$id" || return 1
  fi

  echo "${DL_READINGS[$id]}"
}

# Print the state of a Download read on the given host
function dl-reader-read() {
  setopt local_options err_return

  local host="$1"
  local id="$2"

  # A remote host is read through ssh
  if [[ "$host" != "local" ]]; then
    dl-reader-read-remote "$host" "$id"
    return 0
  fi

  dl-reader-read-local "$id"
}
