# Transcribe an audio file into an SRT file, through Together AI
# The audio is first reduced to a small mono mp3, to stay under the upload limit
# Usage:
# $ audio-to-srt <input> <output>
function audio-to-srt() {
  local input=$1
  local output=$2
  local libFolder="${functions_source[audio-to-srt]:A:h}"

  # Split in two lines, so a missing secret stops the script
  # zsh-lint disable=noSplitLocal
  local apiKey
  if ! apiKey="$(secret-read TOGETHER_AI_API_KEY_STT)"; then
    echoerr "✘ Cannot read the secret TOGETHER_AI_API_KEY_STT"
    return 1
  fi

  local audioPath="$(mktemp --suffix=.mp3)"
  local response=""
  if ffmpeg \
    -loglevel error \
    -y \
    -i "$input" \
    -vn \
    -ac 1 \
    -ar 16000 \
    -b:a 32k \
    "$audioPath"; then
    # The model field must come before the file field
    response="$(
      curl \
        --silent \
        --show-error \
        --fail-with-body \
        --request POST \
        https://api.together.ai/v1/audio/transcriptions \
        --header "Authorization: Bearer $apiKey" \
        --form model="openai/whisper-large-v3" \
        --form language="auto" \
        --form response_format="verbose_json" \
        --form timestamp_granularities="segment" \
        --form file="@${audioPath}"
    )" || response=""
  fi
  rm --force "$audioPath"

  # Extraction or upload failed
  [[ $response == "" ]] && return 1

  print -r -- "$response" | node "$libFolder/segments-to-srt.js" >"$output"
}
