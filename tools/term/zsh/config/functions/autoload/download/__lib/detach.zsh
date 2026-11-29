# Run Downloads in one background process per host
# Sourced by helpers, never called from the shell.
# Usage:
# $ source detach.zsh
# $ dl-detach 20260101-0930-a1f 20260101-0930-b2e
# The Downloads must exist (see dl-meta-create). The Downloads of a host run in
# sequence, each in its destination, with its engine. The pid goes to each meta.json.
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
function dl-detach-folder() {
  setopt local_options err_return

  local host="$1"
  local id="$2"

  # A local Download keeps its output next to its meta.json
  if [[ "$host" == "local" ]]; then
    dl-meta-folder "$id"
    return 0
  fi

  echo "$(dl-host-state-folder "$host")/$id"
}

# Start the Downloads in one process per host, and store its pid in their meta.json
function dl-detach() {
  setopt local_options err_return

  local id
  local hosts=()
  for id in "$@"; do
    hosts+=("$(dl-meta-read "$id" host)")
  done

  local host
  for host in ${(u)hosts}; do
    local hostIds=()
    local triples=()
    for id in "$@"; do
      # The Downloads of another host go in their own process
      [[ "$(dl-meta-read "$id" host)" != "$host" ]] && continue

      local engine="$(dl-meta-read "$id" engine)"
      local url="$(dl-meta-read "$id" source)"
      local folder="$(dl-detach-folder "$host" "$id")"
      hostIds+=("$id")
      triples+=(
        "$folder"
        "$(dl-meta-read "$id" destination)"
        "$(dl-engine-$engine-command "$url")"
      )
    done

    local pid="$(dl-launch-on "$host" "${triples[@]}")"

    # A launch that prints no pid did not start
    [[ "$pid" == "" ]] && return 1

    for id in "${hostIds[@]}"; do
      dl-meta-set-pid "$id" "$pid"
    done
  done
}
