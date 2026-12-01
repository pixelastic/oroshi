# Statusline context segment: the badge of the project and workflow the directory belongs to
# Usage:
# $ getContextSegment "$PWD"  # REPLY is the badge, empty when the directory belongs to no project
function getContextSegment() {
  local currentDir="$1"

  REPLY="$(context-badge "$currentDir")"
}
