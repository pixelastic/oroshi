# Read the dynamic state of a Download on its host
# Sourced by helpers, never called from the shell.
# Usage:
# $ source reader.zsh
# $ dl-reader-read local 20260101-0930-a1f    # 1▮512▮
# Prints: alive▮bytesDone▮exitCode
# Alive is 1 when the process of the Download runs, bytes done is empty when the
# engine cannot tell, and the exit code is empty until the Download ends.
# Fails when the host cannot be read.
# Every host goes through this function, so a remote reader plugs in here.

source "${${(%):-%x}:A:h}/meta.zsh"
source "${${(%):-%x}:A:h}/launcher.zsh"
source "${${(%):-%x}:A:h}/engine-wget.zsh"
source "${${(%):-%x}:A:h}/engine-scribd.zsh"
source "${${(%):-%x}:A:h}/engine-youtube.zsh"
source "${${(%):-%x}:A:h}/engine-anyflip.zsh"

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

# Print the state of a Download read on the given host
function dl-reader-read() {
  setopt local_options err_return

  local host="$1"
  local id="$2"

  # Only the local host has a reader for now
  [[ "$host" != "local" ]] && return 1

  dl-reader-read-local "$id"
}
