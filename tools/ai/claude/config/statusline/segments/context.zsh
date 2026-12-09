# Statusline context segment: the badge of the project and workflow the directory belongs to
# A tangent session gets the tangent badge, named after its state folder slug
# A worker session gets the worker badge, named after its state folder slug
# A session running outside the sandbox (OROSHI_SANDBOX unset) gets the sudo badge first
# The rendered badge is cached in statusline/context-badge.json of the session directory, keyed by directory
# Usage:
# $ getContextSegment "$PWD" abc-123  # REPLY is the badge, empty when the directory belongs to no project
source "$OROSHI_ROOT/tools/ai/claude/config/__lib/sessionDirectory.zsh"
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

# Render the badge of the directory for the session, without any cache
# Usage:
# $ contextBadgeRender "$PWD" abc-123  # REPLY is the badge
function contextBadgeRender() {
  local currentDirectory="$1"
  local sessionId="$2"

  # Sudo mode: sudo badge prefix
  local sudoFlag=()
  [[ "$OROSHI_SANDBOX" != "1" ]] && sudoFlag=(--sudo)

  # Tangent session: tangent badge named after its slug, whatever tab it runs in
  local directory
  if directory="$(tangentFindDirectory "$sessionId")"; then
    REPLY="$(context-badge "$currentDirectory" $sudoFlag --tangent "${directory:t}")"
    return 0
  fi

  # Worker session: worker badge named after its slug, whatever tab it runs in
  if directory="$(workerFindDirectory "$sessionId")"; then
    REPLY="$(context-badge "$currentDirectory" $sudoFlag --worker "${directory:t}")"
    return 0
  fi

  # Normal session: plain badge
  REPLY="$(context-badge "$currentDirectory" $sudoFlag)"
}

function getContextSegment() {
  source help-check || return 0
  local currentDirectory="$1"
  local sessionId="$2"

  # No session: render every time, nothing to cache
  local sessionDirectory="$(sessionDirectory "$sessionId")"
  if [[ "$sessionDirectory" == "" ]]; then
    contextBadgeRender "$currentDirectory" "$sessionId"
    return 0
  fi

  # Hit: the cached directory is the current one
  local cacheFile="${sessionDirectory}/statusline/context-badge.json"
  local cachedBadge
  if cachedBadge="$(jq \
    --exit-status \
    --raw-output \
    --arg cwd "$currentDirectory" \
    'select(.cwd == $cwd) | .badge' \
    "$cacheFile" 2>/dev/null)"; then
    REPLY="$cachedBadge"
    return 0
  fi

  # Miss: render, then save through a temporary file and a rename, so no half-written file is read
  contextBadgeRender "$currentDirectory" "$sessionId"
  mkdir --parents "${cacheFile:h}"
  local temporaryFile="$(mktemp "${cacheFile}.XXXXXX")"
  jq --null-input --compact-output \
    --arg cwd "$currentDirectory" \
    --arg badge "$REPLY" \
    '{cwd: $cwd, badge: $badge}' >"$temporaryFile"
  mv "$temporaryFile" "$cacheFile"
}
