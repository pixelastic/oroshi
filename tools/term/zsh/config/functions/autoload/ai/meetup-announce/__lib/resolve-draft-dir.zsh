# Create or reuse a draft directory keyed by Airtable record ID
# Usage:
# $ resolve-draft-dir <recordId> <meetupName>

source "${0:A:h}/config.zsh"

function resolve-draft-dir() {
  setopt local_options err_return

  local recordId="$1"
  local meetupName="$2"

  local draftRoot="$OROSHI_FOLDER_STATE/claude/meetup-announce"
  local draftDirectory="$draftRoot/$recordId"
  local stateFile="$draftDirectory/state.json"

  # Existing draft directory — update meetupName and return
  if [[ -d "$draftDirectory" ]]; then
    local updated="$(jq --arg name "$meetupName" '.meetupName = $name' "$stateFile")"
    echo "$updated" > "$stateFile"
    echo "$draftDirectory"
    return 0
  fi

  # New draft directory — create folder structure + state.json
  mkdir --parents "$draftDirectory/assets"

  local messageIds=("${earlyMessages[@]}" "${lastMessages[@]}")

  local idsJson="$(printf '%s\n' "${messageIds[@]}" | jq -R . | jq -s .)"

  jq --null-input \
    --arg meetupId "$recordId" \
    --arg meetupName "$meetupName" \
    --argjson ids "$idsJson" \
  '{
      meetupId: $meetupId,
      meetupName: $meetupName,
      messages: ($ids | map({(.): {state: "pending"}}) | add)
    }' \
    > "$stateFile"

  echo "$draftDirectory"
}
