# Statusline context segment: the badge of the project and workflow the directory belongs to
# A tangent session gets the tangent badge, named after its state folder slug
# A worker session gets the worker badge, named after its state folder slug
# Usage:
# $ getContextSegment "$PWD" abc-123  # REPLY is the badge, empty when the directory belongs to no project
TANGENT_FUNCTIONS="$OROSHI_ROOT/tools/term/zsh/config/functions/autoload/ai/tangent"
WORKER_FUNCTIONS="$OROSHI_ROOT/tools/term/zsh/config/functions/autoload/ai/worker"
source "$TANGENT_FUNCTIONS/__lib/tangentFindDirectory.zsh"
source "$WORKER_FUNCTIONS/__lib/workerFindDirectory.zsh"

# Succeed when the session has a tangent marker file
# Uses a glob only, so a normal session costs no external call
# Usage:
# $ sessionIsTangent abc-123
function sessionIsTangent() {
  tangentFindDirectory "$1" >/dev/null
}

# Succeed when the session has a worker marker file
# Uses a glob only, so a normal session costs no external call
# Usage:
# $ sessionIsWorker abc-123
function sessionIsWorker() {
  workerFindDirectory "$1" >/dev/null
}

function getContextSegment() {
  source helper-help-handler || return 0
  local currentDirectory="$1"
  local sessionId="$2"

  # Tangent session: tangent badge named after its slug, whatever tab it runs in
  local directory
  if directory="$(tangentFindDirectory "$sessionId")"; then
    REPLY="$(context-badge "$currentDirectory" --tangent "${directory:t}")"
    return 0
  fi

  # Worker session: worker badge named after its slug, whatever tab it runs in
  if directory="$(workerFindDirectory "$sessionId")"; then
    REPLY="$(context-badge "$currentDirectory" --worker "${directory:t}")"
    return 0
  fi

  # Normal session: plain badge
  REPLY="$(context-badge "$currentDirectory")"
}
