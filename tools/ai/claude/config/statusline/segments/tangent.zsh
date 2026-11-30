# Statusline tangent segment: one yellow icon per open tangent of a Claude session
# Reads the status.txt of each tangent folder of the main session
# REPLY is empty when the session has no open tangent
# Usage:
# $ getTangentSegment abc-123  # REPLY holds the icons for main session abc-123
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

  # One icon per tangent whose status is open
  local icons=""
  for statusFile in "$sessionDirectory"/*/status.txt(N); do
    [[ "$(<"$statusFile")" != "open" ]] && continue
    colorize --reply "$ICONS[tangent]" "tangent-open"
    icons+="$REPLY"
  done
  REPLY="$icons"
}
