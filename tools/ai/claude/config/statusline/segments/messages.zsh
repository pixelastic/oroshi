# Statusline messages segment: the messages icon followed by the model calls since the last compaction
# The color follows the thresholds below, in messages
# Usage:
# $ getMessagesSegment ~/.claude/projects/foo/abc.jsonl
source "${0:A:h}/threshold.zsh"
MESSAGES_LOW=50
MESSAGES_MEDIUM=75
MESSAGES_HIGH=100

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

# REPLY holds the count, 0 included, and is empty when the transcript is missing or unreadable
function getMessagesSegment() {
  local transcriptPath="$1"

  REPLY=""

  icons-load-definitions

  # No readable transcript: no segment
  [[ ! -f "$transcriptPath" || ! -r "$transcriptPath" ]] && return 0

  local count="$(_getMessageCount "$transcriptPath")"

  # A count of 0, as right after a compaction, still shows
  getThresholdColor "$count" $MESSAGES_LOW $MESSAGES_MEDIUM $MESSAGES_HIGH
  REPLY="$(colorize "$ICONS[claude-messages]${count}" $REPLY)"
}
