# Background task helpers: flag background shells and monitors at PreToolUse, list them at Stop
# The Stop hook input lists the background tasks but not their kind: a Monitor and a background shell are both "shell"
# PreToolUse flags the description with a prefix: [bg:<tool_use_id>] or [monitor:<tool_use_id>]
# Stop returns the rewritten description, so the prefix tells the kinds apart
# Usage:
# $ source lib/background.zsh
# $ backgroundFlagWrite bg   # in PreToolUse, after hookInit
# $ backgroundStateSave "$stdinData"  # in Stop, with the hook JSON

source "$OROSHI_ROOT/tools/ai/claude/config/__lib/sessionDirectory.zsh"

# Prefix the description of the hook JSON with the kind flag and the tool use id
# Changes CLAUDE_HOOK_INPUT, so call it directly, never inside $(...)
# Usage:
# $ backgroundFlagWrite bg       # description "Wait" becomes "[bg:toolu_01abc] Wait"
# $ backgroundFlagWrite monitor  # description "Wait" becomes "[monitor:toolu_01abc] Wait"
function backgroundFlagWrite() {
  local kind="$1"
  local flag="[${kind}:$(inputKeyRead '.tool_use_id')]"
  local description="$(inputKeyRead '.tool_input.description')"

  # No description: the flag alone
  if [[ "$description" == "" ]]; then
    inputKeyWrite '.tool_input.description' "$flag"
    return 0
  fi
  inputKeyWrite '.tool_input.description' "${flag} ${description}"
}

# Save the flagged background shells and monitors, and the background subagents, into the statusline/state.json of the session
# The Stop hook is the only writer of .subagents: a foreground subagent is always done at Stop, so it never stays listed
# Keeps the other keys of the file. Does nothing without a session id.
# Usage:
# $ backgroundStateSave "$stdinData"  # .shells, .monitors and .subagents hold {id, status, description}
function backgroundStateSave() {
  local hookInput="$1"
  local sessionId="$(jq --raw-output '.session_id // ""' <<<"$hookInput")"
  local sessionDirectory="$(sessionDirectory "$sessionId")"
  [[ "$sessionDirectory" == "" ]] && return 0

  # A missing or invalid state file starts from an empty object
  local stateFile="${sessionDirectory}/statusline/state.json"
  local currentState="{}"
  json-is-valid --input "$stateFile" 2>/dev/null && currentState="$(cat -- "$stateFile")"

  # Write to a temporary file, then rename it: the statusline never reads a half-written file
  mkdir --parents "${stateFile:h}"
  local temporaryFile="$(mktemp "${stateFile}.XXXXXX")"
  jq --compact-output --argjson input "$hookInput" '
    ($input.background_tasks // []) as $tasks
    | def flagged($prefix):
        [$tasks[] | select((.description // "") | startswith($prefix)) | {id, status, description}];
    .shells = flagged("[bg:")
    | .monitors = flagged("[monitor:")
    | .subagents = [
        $tasks[]
        | select(.type == "subagent")
        | {id, status, description: (.description // "")}
      ]
  ' <<<"$currentState" >"$temporaryFile"
  mv "$temporaryFile" "$stateFile"
}
