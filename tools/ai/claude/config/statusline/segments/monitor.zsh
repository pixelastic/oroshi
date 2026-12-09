# Statusline monitor segment: one icon per running monitor of a Claude session
# Reads the monitors from statusline/state.json in the session directory, written by the Stop hook
# REPLY is empty when the file is missing, invalid, or has no monitor
# Usage:
# $ getMonitorSegment abc-123  # REPLY holds the icons for session abc-123
source "$OROSHI_ROOT/tools/ai/claude/config/__lib/sessionDirectory.zsh"

function getMonitorSegment() {
  source help-check || return 0
  local sessionId="$1"

  REPLY=""

  icons-load-definitions
  colors-load-definitions

  local sessionDirectory="$(sessionDirectory "$sessionId")"

  # No session: no monitor to show
  [[ "$sessionDirectory" == "" ]] && return 0

  local stateFile="${sessionDirectory}/statusline/state.json"

  # Missing or invalid state file: no monitor to show
  [[ ! -f "$stateFile" ]] && return 0
  ! json-is-valid --input "$stateFile" && return 0

  # One blinking icon per running monitor
  local count="$(jq --raw-output '[.monitors // [] | .[] | select(.status == "running")] | length' "$stateFile")"
  [[ "$count" == "0" ]] && return 0

  local icons=""
  local index
  for index in {1..$count}; do
    # shellcheck disable=SC2153 # ICONS is loaded by icons-load-definitions
    colorize --reply "$ICONS[claude-spinoff-monitor]" "claude-spinoff-monitor"
    blink --reply "$REPLY"
    icons+="$REPLY"
  done
  REPLY="$icons"
}
