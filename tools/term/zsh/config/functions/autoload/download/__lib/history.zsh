# Remove the Downloads that have ended from the history
# Sourced by helpers, never called from the shell. Its functions are private: their names start with __dl.
# Usage:
# $ source history.zsh
# $ __dlHistoryClear
# Removes the folder of every Download whose state is neither queued, running
# nor unreachable, because those may still have a process. Does nothing when
# the history is empty.

source "${${(%):-%x}:A:h}/meta.zsh"

# Remove the folder of each Download that has ended
function __dlHistoryClear() {
  setopt local_options err_return

  local rawDownloads="$(dl-list-raw)"

  # Nothing to clear if there is no Download
  [[ "$rawDownloads" == "" ]] && return 0

  local rawDownload
  for rawDownload in ${(f)rawDownloads}; do
    local fields=("${(@ps/▮/)rawDownload}")
    local id="${fields[1]}"
    local state="${fields[6]}"

    # A queued, running or unreachable Download may still have a process
    [[ "$state" == "running" || "$state" == "queued" || "$state" == "unreachable" ]] && continue

    rm \
      --recursive \
      --force \
      "$(__dlMetaFolder "$id")"
  done
}
