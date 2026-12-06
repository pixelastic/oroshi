# Write the metadata of a Download in its folder of the state folder
# Sourced by helpers, never called from the shell. Its functions are private: their names start with __dl.
# Usage:
# $ source meta.zsh
# $ __dlMetaNewId                                                            # 20260101-0930-a1f
# $ __dlMetaFolder 20260101-0930-a1f                                         # $OROSHI_FOLDER_STATE/dl/20260101-0930-a1f
# $ __dlMetaCreate --id $id --title file.bin --source $url --engine wget \
  #     --host local --destination $PWD --total 1024 --pid $$
# $ __dlMetaCreate ... --batch-index 2 --batch-size 5                        # A Download of a Batch
# $ __dlMetaCreate ... --work-folder $folder/files                           # Downloads there, then moves into the destination
# $ __dlMetaCreate ... --state queued                                        # Waits in a Batch until its turn
# $ __dlMetaFreeze $id done 1024                                             # Final state and bytes
# $ __dlMetaRead $id source                                                  # One field of meta.json
# $ __dlMetaSetPid $id 4242                                                  # The pid of the Batch process of a detached Download
# $ __dlMetaSetProgress $id 512                                              # Bytes done of a running Download
# $ __dlMetaSetProbe $id file.bin 1024                                       # The title and the total found by the probe of the engine
# $ __dlMetaSetUnreachable $id                                               # The host does not answer, until the next progress
# An empty --total or bytes means the size is unknown, and is stored as null

# The percent is unknown without bytes done or without a total
# shellcheck disable=SC2016 # $bytesDone is a jq variable, not a shell one
PERCENT_FILTER='if $bytesDone != null and (.bytesTotal // 0) > 0
    then ($bytesDone * 100 / .bytesTotal | floor)
    else null end'

# Print the folder of a Download
function __dlMetaFolder() {
  setopt local_options err_return

  echo "$OROSHI_FOLDER_STATE/dl/$1"
}

# Print a new id, made of the date, the minute and 3 hexadecimal characters
function __dlMetaNewId() {
  setopt local_options err_return

  local id
  local suffix
  local prefix="$(date +%Y%m%d-%H%M)"
  while true; do
    # A command substitution forks, so RANDOM would never advance in this shell
    printf -v suffix '%03x' $((RANDOM % 4096))
    id="$prefix-$suffix"
    [[ ! -e "$(__dlMetaFolder "$id")" ]] && break
  done
  echo "$id"
}

# Create the folder of a Download, with its meta.json in the running state, or the given one
function __dlMetaCreate() {
  setopt local_options err_return

  zparseopts -E -D \
    -id:=flagId \
    -title:=flagTitle \
    -source:=flagSource \
    -engine:=flagEngine \
    -host:=flagHost \
    -destination:=flagDestination \
    -total:=flagTotal \
    -pid:=flagPid \
    -batch-index:=flagBatchIndex \
    -batch-size:=flagBatchSize \
    -work-folder:=flagWorkFolder \
    -state:=flagState

  local id="${flagId[2]}"
  local folder="$(__dlMetaFolder "$id")"
  mkdir --parents "$folder"

  jq \
    --null-input \
    --arg id "$id" \
    --arg title "${flagTitle[2]}" \
    --arg source "${flagSource[2]}" \
    --arg engine "${flagEngine[2]}" \
    --arg host "${flagHost[2]}" \
    --arg destination "${flagDestination[2]}" \
    --arg workFolder "${flagWorkFolder[2]}" \
    --arg state "${flagState[2]:-running}" \
    --argjson bytesTotal "${flagTotal[2]:-null}" \
    --argjson pid "${flagPid[2]:-null}" \
    --argjson batchIndex "${flagBatchIndex[2]:-null}" \
    --argjson batchSize "${flagBatchSize[2]:-null}" \
    --arg now "$(date --iso-8601=seconds)" \
  '{
      id: $id,
      title: $title,
      source: $source,
      engine: $engine,
      host: $host,
      destination: $destination,
      workFolder: (if $workFolder == "" then null else $workFolder end),
      state: $state,
      bytesDone: 0,
      bytesTotal: $bytesTotal,
      percent: 0,
      pid: $pid,
      batchIndex: $batchIndex,
      batchSize: $batchSize,
      startedAt: $now,
      updatedAt: $now
    }' >"$folder/meta.json"
}

# Freeze the final state and the bytes of a Download that has ended
function __dlMetaFreeze() {
  setopt local_options err_return

  local id="$1"
  local state="$2"
  local bytesDone="${3:-null}"
  local metaFile="$(__dlMetaFolder "$id")/meta.json"

  jq \
    --arg state "$state" \
    --argjson bytesDone "$bytesDone" \
    --arg now "$(date --iso-8601=seconds)" \
  '
      .state = $state
      | .bytesDone = $bytesDone
      | .pid = null
      | .updatedAt = $now
      | .percent = (
          if $state == "done" then 100
          else '"$PERCENT_FILTER"' end
        )
    ' "$metaFile" >"$metaFile.tmp"
  mv "$metaFile.tmp" "$metaFile"
}

# Store the bytes done of a running Download, with their percent of the total
function __dlMetaSetProgress() {
  setopt local_options err_return

  local metaFile="$(__dlMetaFolder "$1")/meta.json"

  jq \
    --argjson bytesDone "${2:-null}" \
    --arg now "$(date --iso-8601=seconds)" \
  '
      .bytesDone = $bytesDone
      | .state = "running"
      | .updatedAt = $now
      | .percent = ('"$PERCENT_FILTER"')
    ' "$metaFile" >"$metaFile.tmp"
  mv "$metaFile.tmp" "$metaFile"
}

# Store the title and the total that the probe of the engine found, and keep what it did not find
function __dlMetaSetProbe() {
  setopt local_options err_return

  local metaFile="$(__dlMetaFolder "$1")/meta.json"

  jq \
    --arg title "$2" \
    --argjson bytesTotal "${3:-null}" \
  '
      .title = (if $title == "" then .title else $title end)
      | .bytesTotal = ($bytesTotal // .bytesTotal)
    ' "$metaFile" >"$metaFile.tmp"
  mv "$metaFile.tmp" "$metaFile"
}

# Mark a Download whose host does not answer, and keep its last known numbers
function __dlMetaSetUnreachable() {
  setopt local_options err_return

  local metaFile="$(__dlMetaFolder "$1")/meta.json"

  jq '.state = "unreachable"' "$metaFile" >"$metaFile.tmp"
  mv "$metaFile.tmp" "$metaFile"
}

# Print one field of the meta.json of a Download, empty when the field is null
function __dlMetaRead() {
  setopt local_options err_return

  jq \
    --raw-output \
    --arg field "$2" \
    '.[$field] // empty' "$(__dlMetaFolder "$1")/meta.json"
}

# Store the pid of the process that runs a Download
function __dlMetaSetPid() {
  setopt local_options err_return

  local metaFile="$(__dlMetaFolder "$1")/meta.json"

  jq \
    --argjson pid "$2" \
    '.pid = $pid' "$metaFile" >"$metaFile.tmp"
  mv "$metaFile.tmp" "$metaFile"
}
