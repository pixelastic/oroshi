#!/usr/bin/env zsh
# Render the Claude Code statusline: context, messages, tokens, cost, next cost, cache, worker, tangent, sub-agent and ralph badges on the left, month cost, mcp then model aligned to the right
# The messages count and the mcp badge are read from the transcript at `transcript_path`
# The cache indicator is read from `prompt_cache.warm`
# The mcp badge lists the servers connected in the session
# The right part is padded with no-break spaces up to a fixed full-screen width, so a smaller window crops it
# Before the first message, with no transcript yet, the width is the real screen width
# Usage:
# $ statusline < status.json  # Render from the Claude Code statusLine JSON
# $ statusline --dry-run      # Render with fake session data
set -e

# Load icon and color definitions
icons-load-definitions
colors-load-definitions

# Load the segments, in an explicit list
local segmentsDirectory="$OROSHI_ROOT/tools/ai/claude/config/statusline/segments"
for segmentName in \
  context messages tokens cost nextcost cache model tangent worker subagent background monitor \
  mcp monthcost ralph width; do
  source "$segmentsDirectory/$segmentName.zsh"
done

# Real values from files, fake values for session data
if [[ "$1" == "--dry-run" ]]; then
  local currentDirectory="$PWD"
  local modelName="Sonnet 4.6"
  local modelId="claude-sonnet-5-5"
  local totalCost=0
  local totalTokens=51000
  local sessionId=""
  local transcriptPath=""
  local cacheWarm="true"
else
  local stdinData=$(cat)
  local currentDirectory=$(echo "$stdinData" | jq --raw-output '.workspace.current_dir')
  local modelName=$(echo "$stdinData" | jq --raw-output '.model.display_name')
  local modelId=$(echo "$stdinData" | jq --raw-output '.model.id // ""')
  local totalCost=$(echo "$stdinData" | jq --raw-output '.cost.total_cost_usd // 0 | . * 10000 | round / 10000')
  local totalTokens=$(echo "$stdinData" | jq --raw-output '.context_window.current_usage | (.input_tokens + .output_tokens + .cache_creation_input_tokens + .cache_read_input_tokens)')
  local sessionId=$(echo "$stdinData" | jq --raw-output '.session_id // ""')
  local transcriptPath=$(echo "$stdinData" | jq --raw-output '.transcript_path // ""')
  local cacheWarm=$(echo "$stdinData" | jq --raw-output '.prompt_cache.warm | if . == null then "" else tostring end')
fi

local statusline=()

# Unused info {{{
# Model (effort)
# local settingsFile=~/.claude/settings.json
# local effortLevel=$(jq -r '.effortLevel // "medium"' "$settingsFile")
# }}}

# Context (badge of the project and workflow)
getContextSegment "$currentDirectory" "$sessionId"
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

# Estimated cost of the next message
getNextCostSegment "$modelId" "$totalTokens" "$cacheWarm"
[[ "$REPLY" != "" ]] && statusline+=("$REPLY")

# Prompt cache state
getCacheSegment "$cacheWarm" "$totalTokens"
[[ "$REPLY" != "" ]] && statusline+=("$REPLY")

# Workers: one icon per unread worker of the session
getWorkerSegment "$sessionId"
[[ "$REPLY" != "" ]] && statusline+=("$REPLY")

# Tangents: one icon per open tangent of the session
getTangentSegment "$sessionId"
[[ "$REPLY" != "" ]] && statusline+=("$REPLY")

# Sub-agent marker, replaced by the subagent-status mod
getSubagentSegment
[[ "$REPLY" != "" ]] && statusline+=("$REPLY")

# Background shell icons
getBackgroundSegment "$sessionId"
[[ "$REPLY" != "" ]] && statusline+=("$REPLY")

# Monitor icons
getMonitorSegment "$sessionId"
[[ "$REPLY" != "" ]] && statusline+=("$REPLY")

# Session ID
# local displaySession="$(colorize "[${sessionId}]" $COLORS[claude-sessionId])"
# statusline+=("$displaySession")

# Ralph plan progress and auto mode
getRalphSegment "$currentDirectory"
[[ "$REPLY" != "" ]] && statusline+=("$REPLY")

# Right part, read as month cost, mcp then model
# The MCP list is cut with an ellipsis when the line has no room for all of it
local rightSegments=()

# Month cost, before the MCP servers
getMonthCostSegment
[[ "$REPLY" != "" ]] && rightSegments+=("$REPLY")

# Model, rendered first as the MCP servers get the room it leaves
getModelSegment "$modelName"
local modelSegment="$REPLY"

# Before the first message there is no transcript yet, and Claude Code then crops the line at the real screen width
local availableWidth=152
[[ ! -r "$transcriptPath" ]] && availableWidth=147

local separator=$'\u00a0'
local left="${(pj:$separator:)statusline}"
getVisibleWidth "$left"
local leftWidth=$REPLY

# MCP Servers, cut to the room left by the other segments
# 2 columns are kept: the gap between both parts and the separator of the MCP segment
getVisibleWidth "${(j: :)${(@)rightSegments}} $modelSegment"
getMcpSegment "$transcriptPath" $((availableWidth - leftWidth - REPLY - 2))
[[ "$REPLY" != "" ]] && rightSegments+=("$REPLY")

# Model, after the MCP servers
[[ "$modelSegment" != "" ]] && rightSegments+=("$modelSegment")

# Join the non-empty segments with a no-break space
local right="${(pj:$separator:)rightSegments}"

# Claude Code does not redraw the statusline when the window is resized, it only crops it
# So the right part is aligned on a fixed full-screen width, not on COLUMNS
# Claude Code counts each nerd font glyph (private use area) as 2 columns
getVisibleWidth "$right"
local gap=$((availableWidth - leftWidth - REPLY))

local line
if [[ "$right" == "" ]]; then
  # Nothing on the right
  line="$left"
elif ((gap >= 1)); then
  # Pad with no-break spaces to push the right part to the right edge
  line="${left}${(pl:$gap::$separator:)${:-}}${right}"
else
  # No room for the right part: show only the left part
  line="$left"
fi

# Outside the sandbox, the whole line sits on the sudo background
# Every color reset is followed by the background again, so the gaps between segments keep it
if [[ "$OROSHI_SANDBOX" != "1" ]]; then
  local reset=$'\e[0m'
  local sudoBackground=$'\e[48;5;'"$COLORS[claude-sudo-background]"m
  line="${sudoBackground}${line//$reset/${reset}${sudoBackground}}${reset}"
fi

print "$line"
