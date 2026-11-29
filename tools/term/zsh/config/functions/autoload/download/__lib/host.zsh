# Turn a local path into the Host that holds it, and its folder on that Host
# Sourced by helpers, never called from the shell.
# Usage:
# $ source host.zsh
# $ dl-host-is-remote ~/local/mount/hylea/_unsorted      # Succeeds on a //host/share mount
# $ dl-host-resolve ~/local/mount/hylea/_unsorted        # hylea▮/volume2/media/_unsorted
# $ dl-host-state-folder hylea                           # /var/services/homes/tim/local/tmp/oroshi/dl
# The source of the mount (//hylea/media) gives the SSH host and the share. The
# real folder of the share is found on the host, and cached in
# $OROSHI_FOLDER_STATE/dl/shares/<host>-<share>. The home of the host is read
# once, and cached in $OROSHI_FOLDER_STATE/dl/hosts/<host>-home.
# Every ssh call goes through dl-host-ssh, which gives up after 5 seconds.

# Run a command on a host, and give up fast on a host that does not answer
# BatchMode refuses a password prompt, so a down NAS never waits for the keyboard
function dl-host-ssh() {
  ssh \
    -o BatchMode=yes \
    -o ConnectTimeout=5 \
    "$@"
}

# Succeed if the path lives on a mount of a //host/share source
function dl-host-is-remote() {
  setopt local_options err_return

  # A local disk has no host
  path-is-mount "$1" || return 1

  [[ "$(path-mount-source "$1")" == //*/* ]]
}

# Print the real folder of a share on a host, read from the cache when possible
function dl-host-share-folder() {
  setopt local_options err_return

  local host="$1"
  local share="$2"
  local cacheFile="$OROSHI_FOLDER_STATE/dl/shares/$host-$share"

  if [[ -f "$cacheFile" ]]; then
    cat "$cacheFile"
    return 0
  fi

  # The share lives on one of the volumes of the NAS
  local found=""
  # The share name is expanded here, and the glob on the host
  # shellcheck disable=SC2029
  found="$(dl-host-ssh "$host" "ls -d /volume*/$share")" || true
  local folders=("${(@f)found}")
  folders=("${(@)folders:#}")

  if (( ${#folders} == 0 )); then
    echoerr "Share folder not found for $share on $host"
    return 1
  fi

  # Two volumes with the same share: there is no way to guess
  if (( ${#folders} > 1 )); then
    echoerr "Ambiguous share folder for $share on $host: ${folders[*]}"
    return 1
  fi

  mkdir -p "${cacheFile:h}"
  echo "${folders[1]}" >"$cacheFile"
  echo "${folders[1]}"
}

# Print the host and the folder on the host of a path of a mount, separated by ▮
function dl-host-resolve() {
  setopt local_options err_return

  local localPath="${1:a}"

  # A local path has no host
  dl-host-is-remote "$localPath" || return 1

  # //hylea/media/sub gives the host hylea, the share media, and the folder /sub of the share
  local source="$(path-mount-source "$localPath")"
  local mountRoot="$(path-mount-root "$localPath")"
  local hostAndShare="${source#//}"
  local host="${hostAndShare%%/*}"
  local sharePath="${hostAndShare#*/}"
  local share="${sharePath%%/*}"
  local shareSubfolder="${sharePath#"$share"}"

  local shareFolder="$(dl-host-share-folder "$host" "$share")"
  # The share folder could not be found, and its function printed why
  [[ "$shareFolder" == "" ]] && return 1

  echo "${host}▮${shareFolder}${shareSubfolder}${localPath#"$mountRoot"}"
}

# Print the folder of the Downloads on a host, under the home of the host
function dl-host-state-folder() {
  setopt local_options err_return

  local host="$1"
  local cacheFile="$OROSHI_FOLDER_STATE/dl/hosts/$host-home"

  if [[ ! -f "$cacheFile" ]]; then
    local remoteHome=""
    # $HOME must expand on the host, not here
    # shellcheck disable=SC2016
    remoteHome="$(dl-host-ssh "$host" 'echo $HOME')" || return 1
    # A host that prints no home cannot hold a state folder
    [[ "$remoteHome" == "" ]] && return 1

    mkdir -p "${cacheFile:h}"
    echo "$remoteHome" >"$cacheFile"
  fi

  echo "$(<"$cacheFile")/local/tmp/oroshi/dl"
}
