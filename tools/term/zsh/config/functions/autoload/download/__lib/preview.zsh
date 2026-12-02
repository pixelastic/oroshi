# Print the metadata of a Download and the tail of its output.log
# Sourced by helpers, never called from the shell. Its functions are private: their names start with __dl.
# Usage:
# $ source preview.zsh
# $ __dlPreviewPrint 20260101-0930-a1f
# The source has no query string, because it can hold a token.
# Reads dl-list-raw, so the numbers are the ones dl-list shows.

PREVIEW_LOG_LINES=20

source "${${(%):-%x}:A:h}/meta.zsh"

# Print the metadata, then the last lines of the log, of one Download
function __dlPreviewPrint() {
  setopt local_options err_return

  local id="$1"

  local rawDownloads="$(dl-list-raw)"
  local rawDownload
  for rawDownload in ${(f)rawDownloads}; do
    local fields=("${(@ps/▮/)rawDownload}")
    [[ "${fields[1]}" == "$id" ]] && break
    fields=()
  done

  # Nothing to preview for an unknown id
  (( ${#fields} == 0 )) && return 0

  local bytesTotal="${fields[8]}"
  local percent="${fields[9]}"
  local size="unknown"
  [[ "$bytesTotal" != "" ]] && size="$(numfmt --to=iec "$bytesTotal")"
  local progress="unknown"
  [[ "$percent" != "" ]] && progress="${percent}%"

  local sourceUrl="$(__dlMetaRead "$id" source)"
  echo "Source:      ${sourceUrl%%\?*}"
  echo "Engine:      ${fields[3]}"
  echo "Host:        ${fields[4]}"
  echo "Destination: ${fields[5]/#$HOME/~}"
  echo "Size:        $size"
  echo "Progress:    $progress"
  echo "State:       ${fields[6]}"
  echo "Started:     ${${fields[10]%%[+Z]*}/T/ }"

  local logFile="$(__dlMetaFolder "$id")/output.log"
  # No log to show before the Download writes output
  [[ ! -f "$logFile" ]] && return 0
  echo
  tail --lines "$PREVIEW_LOG_LINES" "$logFile"
}
