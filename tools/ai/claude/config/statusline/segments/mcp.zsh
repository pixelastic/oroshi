# Statusline MCP segment and the list of MCP servers it shows
source "$OROSHI_ROOT/tools/ai/claude/config/statusline/segments/width.zsh"

# List the MCP servers connected in a Claude transcript, one raw name per line
# A server is connected when it has a tool other than its authentication tools
# Entries are replayed in file order, so late connections appear and removals disappear
# Empty output when the transcript is missing, unreadable, empty, or has no MCP tools
# Lines that are not valid JSON are skipped
function _getMcpServers() {
  local transcriptPath="$1"

  # No readable transcript: no servers to list
  [[ ! -f "$transcriptPath" || ! -r "$transcriptPath" ]] && return 0

  # Prefilter with grep: much faster than parsing every line with jq.
  # Tool names look like mcp__<server>__<tool>
  local servers="$(
    grep --fixed-strings 'deferred_tools_delta' "$transcriptPath" \
      | jq --null-input --raw-input --raw-output '
        # Replay every entry in file order: add the new tools, then drop the removed ones
        reduce (
          inputs
          | fromjson?
          | select(.attachment?.type? == "deferred_tools_delta")
          | .attachment
        ) as $delta ([]; (. + ($delta.addedNames // [])) - ($delta.removedNames // []))
        | .[]
        | select(startswith("mcp__"))
        | split("__")
        | select(.[2:] | join("__") | IN("authenticate", "complete_authentication") | not)
        | .[1]
      '
  )"

  # No connected server: nothing to list
  [[ "$servers" == "" ]] && return 0

  # Unique names, in order of first appearance
  print -l ${(u)${(f)servers}}
}

# Statusline MCP segment: the connected MCP servers of a Claude session
# Servers are shown under their alias (claude-mcp-<name> icon), or their raw
# name when they have none, joined by spaces
# With a maximum width, the list is cut between two names and ends with an ellipsis
# REPLY is empty when no server is connected, or when the maximum width is below 1
# Usage:
# $ getMcpSegment ~/.claude/projects/foo/abc.jsonl     # REPLY holds the server badges
# $ getMcpSegment ~/.claude/projects/foo/abc.jsonl 40  # Same, on 40 columns at most
function getMcpSegment() {
  local transcriptPath="$1"
  local maxWidth="$2"

  REPLY=""

  icons-load-definitions
  colors-load-definitions

  local servers="$(_getMcpServers "$transcriptPath")"

  # No connected server: no segment
  [[ "$servers" == "" ]] && return 0

  local names=()
  for server in ${(f)servers}; do
    colorize --reply "${ICONS[claude-mcp-${server}]:-$server}" "claude-mcp"
    names+=("$REPLY")
  done
  local list="${(j: :)names}"

  # No maximum width, or the whole list fits
  getVisibleWidth "$list"
  if [[ "$maxWidth" == "" ]] || ((REPLY <= maxWidth)); then
    REPLY="$list"
    return 0
  fi

  # Not even the ellipsis fits
  REPLY=""
  ((maxWidth < 1)) && return 0

  # Drop names from the end until the rest and the ellipsis fit
  colorize --reply "…" "claude-mcp"
  local ellipsis="$REPLY"
  while ((${#names})); do
    names[-1]=()
    getVisibleWidth "${(j: :)${(@)names}} $ellipsis"
    ((${#names} && REPLY <= maxWidth)) && break
  done
  names+=("$ellipsis")
  REPLY="${(j: :)names}"
}
