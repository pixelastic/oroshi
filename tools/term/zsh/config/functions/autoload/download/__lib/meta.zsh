# Write the metadata of a Download in its folder of the state folder
# Sourced by helpers, never called from the shell.
# Usage:
# $ source meta.zsh
# $ dl-meta-new-id                                 # 20260101-0930-a1f
# $ dl-meta-folder 20260101-0930-a1f               # $OROSHI_FOLDER_STATE/dl/20260101-0930-a1f
# $ dl-meta-create --id $id --title file.bin --source $url --engine wget \
  #     --host local --destination $PWD --total 1024 --pid $$
# $ dl-meta-create ... --batch-index 2 --batch-size 5   # A Download of a Batch
# $ dl-meta-create ... --work-folder $folder/files      # Downloads there, then moves into the destination
# $ dl-meta-freeze $id done 1024                   # Final state and bytes
# $ dl-meta-read $id source                        # One field of meta.json
# $ dl-meta-set-pid $id 4242                        # The process of a detached Download
# $ dl-meta-set-progress $id 512                   # Bytes done of a running Download
# $ dl-meta-set-unreachable $id                    # The host does not answer, until the next progress
# An empty --total or bytes means the size is unknown, and is stored as null

# The percent is unknown without bytes done or without a total
# shellcheck disable=SC2016 # $bytesDone is a jq variable, not a shell one
PERCENT_FILTER='if $bytesDone != null and (.bytesTotal // 0) > 0
    then ($bytesDone * 100 / .bytesTotal | floor)
    else null end'

# Print the folder of a Download
function dl-meta-folder() {
  setopt local_options err_return

  echo "$OROSHI_FOLDER_STATE/dl/$1"
}

# Print a new id, made of the date, the minute and 3 hexadecimal characters
function dl-meta-new-id() {
  setopt local_options err_return

  local id
  local suffix
  local prefix="$(date +%Y%m%d-%H%M)"
  while true; do
    # A command substitution forks, so RANDOM would never advance in this shell
    printf -v suffix '%03x' $((RANDOM % 4096))
    id="$prefix-$suffix"
    [[ ! -e "$(dl-meta-folder "$id")" ]] && break
  done
  echo "$id"
}

# Create the folder of a Download, with its meta.json in the running state
function dl-meta-create() {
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
    -work-folder:=flagWorkFolder

  local id="${flagId[2]}"
  local folder="$(dl-meta-folder "$id")"
  mkdir -p "$folder"

  jq \
    --null-input \
    --arg id "$id" \
    --arg title "${flagTitle[2]}" \
    --arg source "${flagSource[2]}" \
    --arg engine "${flagEngine[2]}" \
    --arg host "${flagHost[2]}" \
    --arg destination "${flagDestination[2]}" \
    --arg workFolder "${flagWorkFolder[2]}" \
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
      state: "running",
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
function dl-meta-freeze() {
  setopt local_options err_return

  local id="$1"
  local state="$2"
  local bytesDone="${3:-null}"
  local metaFile="$(dl-meta-folder "$id")/meta.json"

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
function dl-meta-set-progress() {
  setopt local_options err_return

  local metaFile="$(dl-meta-folder "$1")/meta.json"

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

# Mark a Download whose host does not answer, and keep its last known numbers
function dl-meta-set-unreachable() {
  setopt local_options err_return

  local metaFile="$(dl-meta-folder "$1")/meta.json"

  jq '.state = "unreachable"' "$metaFile" >"$metaFile.tmp"
  mv "$metaFile.tmp" "$metaFile"
}

# Print one field of the meta.json of a Download, empty when the field is null
function dl-meta-read() {
  setopt local_options err_return

  jq \
    --raw-output \
    --arg field "$2" \
    '.[$field] // empty' "$(dl-meta-folder "$1")/meta.json"
}

# Store the pid of the process that runs a Download
function dl-meta-set-pid() {
  setopt local_options err_return

  local metaFile="$(dl-meta-folder "$1")/meta.json"

  jq \
    --argjson pid "$2" \
    '.pid = $pid' "$metaFile" >"$metaFile.tmp"
  mv "$metaFile.tmp" "$metaFile"
}
