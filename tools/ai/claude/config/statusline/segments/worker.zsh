# Statusline worker segment: one green icon per unread (open or closed) worker of a Claude session
# Reads the status.txt of each worker folder of the main session
# An acknowledged worker shows nothing
# REPLY is empty when the session has no worker to show
# Usage:
# $ getWorkerSegment abc-123  # REPLY holds the icons for main session abc-123
setopt local_options bare_glob_qual
WORKER_FUNCTIONS="$OROSHI_ROOT/tools/term/zsh/config/functions/autoload/ai/worker"
source "$WORKER_FUNCTIONS/__lib/workerGetDirectory.zsh"

function getWorkerSegment() {
  local mainSessionId="$1"

  REPLY=""

  icons-load-definitions
  colors-load-definitions

  local sessionDirectory="$(workerGetDirectory "$mainSessionId")"

  # No session: no workers to show
  [[ "$sessionDirectory" == "" ]] && return 0

  # One icon per worker that is open or closed
  local icons=""
  local statusFile
  for statusFile in "$sessionDirectory"/*/status.txt(N); do
    local workerStatus="$(<"$statusFile")"
    [[ "$workerStatus" != (open|closed) ]] && continue
    colorize --reply "$ICONS[claude-spinoff-worker]" "claude-spinoff-worker-icon"
    # Only an open worker is running: blink it
    [[ "$workerStatus" == "open" ]] && blink --reply "$REPLY"
    icons+="$REPLY"
  done
  REPLY="$icons"
}
