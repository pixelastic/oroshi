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
# REPLY is empty when no server is connected
# Usage:
# $ getMcpSegment ~/.claude/projects/foo/abc.jsonl  # REPLY holds the server badges
function getMcpSegment() {
  local transcriptPath="$1"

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
  REPLY="${(j: :)names}"
}
