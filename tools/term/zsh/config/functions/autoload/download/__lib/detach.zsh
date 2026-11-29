# Run Downloads in one background process
# Sourced by helpers, never called from the shell.
# Usage:
# $ source detach.zsh
# $ dl-detach 20260101-0930-a1f 20260101-0930-b2e
# The Downloads must exist (see dl-meta-create). They run in sequence, each in
# its destination, with its engine. The pid goes to each meta.json.

source "${${(%):-%x}:A:h}/meta.zsh"
source "${${(%):-%x}:A:h}/launcher.zsh"
source "${${(%):-%x}:A:h}/engine-wget.zsh"
source "${${(%):-%x}:A:h}/engine-scribd.zsh"
source "${${(%):-%x}:A:h}/engine-youtube.zsh"
source "${${(%):-%x}:A:h}/engine-anyflip.zsh"

# Start the Downloads in one process, and store its pid in their meta.json
function dl-detach() {
  setopt local_options err_return

  local id
  local triples=()
  for id in "$@"; do
    local engine="$(dl-meta-read "$id" engine)"
    local url="$(dl-meta-read "$id" source)"
    triples+=(
      "$(dl-meta-folder "$id")"
      "$(dl-meta-read "$id" destination)"
      "$(dl-engine-$engine-command "$url")"
    )
  done

  local pid="$(dl-launch-detached "${triples[@]}")"
  for id in "$@"; do
    dl-meta-set-pid "$id" "$pid"
  done
}
