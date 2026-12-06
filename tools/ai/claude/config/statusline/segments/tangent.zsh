# Statusline tangent segment: one yellow icon per open or closed tangent of a Claude session
# Reads the status.txt of each tangent folder of the main session
# An acknowledged tangent shows nothing
# REPLY is empty when the session has no tangent to show
# Usage:
# $ getTangentSegment abc-123  # REPLY holds the icons for main session abc-123
setopt local_options bare_glob_qual
TANGENT_FUNCTIONS="$OROSHI_ROOT/tools/term/zsh/config/functions/autoload/ai/tangent"
source "$TANGENT_FUNCTIONS/__lib/tangentGetDirectory.zsh"

function getTangentSegment() {
  local mainSessionId="$1"

  REPLY=""

  icons-load-definitions
  colors-load-definitions

  local sessionDirectory="$(tangentGetDirectory "$mainSessionId")"

  # No session: no tangents to show
  [[ "$sessionDirectory" == "" ]] && return 0

  # One icon per tangent that is open or closed
  local icons=""
  for statusFile in "$sessionDirectory"/*/status.txt(N); do
    local tangentStatus="$(<"$statusFile")"
    [[ "$tangentStatus" != (open|closed) ]] && continue
    colorize --reply "$ICONS[claude-spinoff-tangent]" "claude-spinoff-tangent-icon"
    # Only an open tangent is running: blink it
    [[ "$tangentStatus" == "open" ]] && blink --reply "$REPLY"
    icons+="$REPLY"
  done
  REPLY="$icons"
}
