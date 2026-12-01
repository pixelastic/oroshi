#!/usr/bin/env zsh
# Render the Claude Code statusline with context, messages, tokens, cost, cache, model, tangent, sub-agent, mcp, plan and ralph auto badges
# The messages count and the mcp badge are read from the transcript at `transcript_path`
# The cache indicator is read from `prompt_cache.warm`
# The mcp badge lists the servers connected in the session
# Usage:
# $ statusline < status.json  # Render from the Claude Code statusLine JSON
# $ statusline --dry-run      # Render with fake session data
set -e

# Load icon and color definitions
icons-load-definitions
colors-load-definitions

# Load the segments, in an explicit list
local segmentsDirectory="$OROSHI_ROOT/tools/ai/claude/config/statusline/segments"
for segmentName in context messages tokens cost cache model tangent subagent mcp ralph; do
  source "$segmentsDirectory/$segmentName.zsh"
done

# Real values from files, fake values for session data
if [[ "$1" == "--dry-run" ]]; then
  local currentDir="$PWD"
  local modelName="Sonnet 4.6"
  local totalCost=0
  local totalTokens=51000
  local sessionId=""
  local transcriptPath=""
  local cacheWarm="true"
else
  local stdinData=$(cat)
  local currentDir=$(echo "$stdinData" | jq -r '.workspace.current_dir')
  local modelName=$(echo "$stdinData" | jq -r '.model.display_name')
  local totalCost=$(echo "$stdinData" | jq -r '.cost.total_cost_usd // 0 | . * 10000 | round / 10000')
  local totalTokens=$(echo "$stdinData" | jq -r '.context_window.current_usage | (.input_tokens + .output_tokens + .cache_creation_input_tokens + .cache_read_input_tokens)')
  local sessionId=$(echo "$stdinData" | jq -r '.session_id // ""')
  local transcriptPath=$(echo "$stdinData" | jq -r '.transcript_path // ""')
  local cacheWarm=$(echo "$stdinData" | jq -r '.prompt_cache.warm | if . == null then "" else tostring end')
fi

local statusline=()

# Unused info {{{
# Model (effort)
# local settingsFile=~/.claude/settings.json
# local effortLevel=$(jq -r '.effortLevel // "medium"' "$settingsFile")
# }}}

# Context (badge of the project and workflow)
getContextSegment "$currentDir"
[[ "$REPLY" != "" ]] && statusline+=("$REPLY")

# Messages since the last compaction
getMessagesSegment "$transcriptPath"
[[ "$REPLY" != "" ]] && statusline+=("$REPLY")

# Tokens used
getTokensSegment "$totalTokens"
[[ "$REPLY" != "" ]] && statusline+=("$REPLY")

# Cost
getCostSegment "$totalCost"
[[ "$REPLY" != "" ]] && statusline+=("$REPLY")

# Prompt cache state
getCacheSegment "$cacheWarm"
[[ "$REPLY" != "" ]] && statusline+=("$REPLY")

# Model
getModelSegment "$modelName"
[[ "$REPLY" != "" ]] && statusline+=("$REPLY")

# Tangents: one icon per open tangent of the session
getTangentSegment "$sessionId"
[[ "$REPLY" != "" ]] && statusline+=("$REPLY")

# Sub-agent dots
getSubagentSegment "$sessionId"
[[ "$REPLY" != "" ]] && statusline+=("$REPLY")

# Session ID
# local displaySession="$(colorize "[${sessionId}]" $COLORS[claude-sessionId])"
# statusline+=("$displaySession")

# MCP Servers
getMcpSegment "$transcriptPath"
[[ "$REPLY" != "" ]] && statusline+=("$REPLY")

# Ralph plan progress and auto mode
getRalphSegment "$currentDir"
[[ "$REPLY" != "" ]] && statusline+=("$REPLY")

# Join the non-empty segments with a no-break space
local separator=$'\u00a0'
print "${(pj:$separator:)statusline}"
