# Statusline context segment: the badge of the project and workflow the directory belongs to
# A tangent session gets the tangent badge, named after its kitty tab title
# Usage:
# $ getContextSegment "$PWD" abc-123  # REPLY is the badge, empty when the directory belongs to no project
TANGENT_FUNCTIONS="$OROSHI_ROOT/tools/term/zsh/config/functions/autoload/ai/tangent"
source "$TANGENT_FUNCTIONS/__lib/tangentFindDirectory.zsh"

# Succeed when the session has a tangent marker file
# Uses a glob only, so a normal session costs no external call
# Usage:
# $ sessionIsTangent abc-123
function sessionIsTangent() {
  tangentFindDirectory "$1" >/dev/null
}

function getContextSegment() {
  local currentDir="$1"
  local sessionId="$2"

  # Normal session: plain badge, no kitty call
  if ! sessionIsTangent "$sessionId"; then
    REPLY="$(context-badge "$currentDir")"
    return 0
  fi

  REPLY="$(context-badge "$currentDir" --tangent "$(kitty-tab-title)")"
}
