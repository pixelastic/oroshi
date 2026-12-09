# Summary file of one Claude session: tokens per model, and their cost
# Streamed duplicates count once, keeping the last chunk of each message id
# Subagent transcripts count with their parent session
# The file is stored under the state folder, by the UTC date of the first message of the session
# Usage:
# $ __claude-cost-session-write ~/.claude/projects/-home-tim/abc-123.jsonl  # Prints the path of the session file
setopt local_options bare_glob_qual

source "${0:A:h}/claude-cost-price.zsh"
source "${0:A:h}/claude-cost-file.zsh"

# Print the tokens per model of the transcripts given as arguments, as JSON
function __claude-cost-session-models() {
  jq \
    --null-input \
    --raw-input \
    --compact-output \
  '
      # Assistant messages with usage, one per message id: later chunks replace earlier ones
      reduce (
        inputs
        | fromjson?
        | select(.type == "assistant" and .message.id? != null and .message.usage? != null)
        | .message
      ) as $message ({}; .[$message.id] = $message)
      | reduce .[] as $message ({};
          # Without the cache_creation split, all cache writes count as 5-minute writes
          ($message.usage.cache_creation // null) as $cacheCreation
          | .[$message.model // "unknown"] |= (
              (. // {input: 0, output: 0, cacheRead: 0, cacheWrite5m: 0, cacheWrite1h: 0})
              | .input += ($message.usage.input_tokens // 0)
              | .output += ($message.usage.output_tokens // 0)
              | .cacheRead += ($message.usage.cache_read_input_tokens // 0)
              | .cacheWrite5m += (
                  if $cacheCreation == null then ($message.usage.cache_creation_input_tokens // 0)
                  else ($cacheCreation.ephemeral_5m_input_tokens // 0)
                  end
                )
              | .cacheWrite1h += ($cacheCreation.ephemeral_1h_input_tokens // 0)
            )
        )
    ' \
    "$@"
}

# Write the session file of a transcript, and print its path
# Nothing is written for a transcript without timestamp
function __claude-cost-session-write() {
  local transcriptPath="$1"
  local sessionId="${transcriptPath:t:r}"
  local costDirectory="${CLAUDE_COST_DIR:-$OROSHI_FOLDER_STATE/claude/cost}"

  # The time is taken before reading the transcript, so a message appended during the computation is newer
  local computedAt="$(date --utc +%Y-%m-%dT%H:%M:%S.%3NZ)"

  local startTime="$(
    jq \
      --null-input \
      --raw-input \
      --raw-output \
      'first(inputs | fromjson? | .timestamp // empty)' \
      "$transcriptPath"
  )"

  # No message in the transcript, no opening date
  [[ "$startTime" == "" ]] && return 0

  local transcripts=("$transcriptPath" "${transcriptPath:r}"/**/*.jsonl(N))
  local models="$(__claude-cost-session-models $transcripts)"
  local cost="$(print -r -- "$models" | __claude-cost-price)"

  # Path date is the UTC date of the first message, so a session counts under its opening day
  local sessionDirectory="$costDirectory/sessions/${startTime[1,4]}/${startTime[6,7]}/${startTime[9,10]}"
  local sessionFile="$sessionDirectory/$startTime-$sessionId.json"
  jq \
    --null-input \
    --arg startTime "$startTime" \
    --arg computedAt "$computedAt" \
    --argjson cost "$cost" \
    --argjson models "$models" \
  '
      {
        sessionStartTime: $startTime,
        lastCostComputationTime: $computedAt,
        cost: $cost,
        models: $models
      }
    ' \
    | __claude-cost-file-write "$sessionFile"
  print -r -- "$sessionFile"
}

# Succeed when no transcript of the session, subagents included, changed since the session file computation
# The transcript times keep their milliseconds: a message appended during the computation is newer than the stored time
function __claude-cost-session-is-fresh() {
  local transcriptPath="$1"
  local sessionId="${transcriptPath:t:r}"
  local costDirectory="${CLAUDE_COST_DIR:-$OROSHI_FOLDER_STATE/claude/cost}"

  # The file is stored under the opening date, which is unknown without reading the transcript
  local sessionFiles=("$costDirectory"/sessions/*/*/*/*-$sessionId.json(N))

  # A session without file is computed
  [[ ${#sessionFiles} -eq 0 ]] && return 1

  local computedAt="$(
    jq \
      --raw-output \
      '.lastCostComputationTime | (.[0:19] + "Z" | fromdate) + ((.[20:23] | tonumber) / 1000)' \
      "$sessionFiles[1]"
  )"

  local transcripts=("$transcriptPath" "${transcriptPath:r}"/**/*.jsonl(N))
  local changes=(${(On)${(f)"$(stat --format=%.3Y $transcripts)"}})
  (( changes[1] <= computedAt ))
}
