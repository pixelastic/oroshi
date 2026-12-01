# Statusline messages segment: the model calls since the last compaction, in the alert color above 100
# Usage:
# $ getMessagesSegment ~/.claude/projects/foo/abc.jsonl
ALERT_MESSAGES=100

# Print the number of model calls since the last compaction of a Claude transcript
# One model call is stored as several assistant entries sharing a request identifier, so they are counted once
# Without a compaction boundary, the whole transcript counts
# Prints 0 when the transcript is missing, unreadable or empty
# Lines that are not valid JSON are skipped
function _getMessageCount() {
  local transcriptPath="$1"

  # No readable transcript: no message
  if [[ ! -f "$transcriptPath" || ! -r "$transcriptPath" ]]; then
    print 0
    return 0
  fi

  # Prefilter with grep: much faster than parsing every line with jq
  grep --extended-regexp '"type":"assistant"|"subtype":"compact_boundary"' "$transcriptPath" \
  | jq --null-input --raw-input '
      # Replay every entry in file order: a boundary forgets the calls before it
      reduce (inputs | fromjson?) as $entry ({};
        if $entry.subtype? == "compact_boundary" then {}
        elif $entry.type? == "assistant" and $entry.requestId? != null then
          .[$entry.requestId] = true
        else . end
      ) | length
    '
}

# REPLY holds the count, empty when there is no message
function getMessagesSegment() {
  local transcriptPath="$1"

  REPLY=""

  colors-load-definitions

  local count="$(_getMessageCount "$transcriptPath")"

  # No message: no segment
  ((count == 0)) && return 0

  local messagesColor=$COLORS[claude-contextNormal]
  ((count > ALERT_MESSAGES)) && messagesColor=$COLORS[claude-alert]
  REPLY="$(colorize "${count}msg" $messagesColor)"
}
