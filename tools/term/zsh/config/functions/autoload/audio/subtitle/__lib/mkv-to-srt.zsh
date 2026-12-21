# Extract an embedded subtitle track of a video into an SRT file
# The track is chosen with pickSubtitleTrack: the given language, else English,
# then French, then the first track. No API call is made
# Without a fitting track, the audio is transcribed with audio-to-srt (the
# caller must have sourced it)
# Usage:
# $ mkv-to-srt <input> <output> [language]   # language is a code (en, fr), or auto
function mkv-to-srt() {
  local input=$1
  local output=$2
  local language=${3:-auto}
  local videoLibFolder="${functions_source[mkv-to-srt]:A:h:h:h:h}/video/subtitle/__lib"

  # Without a forced language, the picker applies its own preference
  local forcedLanguage=""
  [[ $language != "auto" ]] && forcedLanguage=$language

  # zsh-lint disable=noSplitLocal
  local tracks
  tracks="$(video-subtitle-list "$input")" || return 1

  # zsh-lint disable=noSplitLocal
  local index
  index="$(print -r -- "$tracks" | node "$videoLibFolder/pick-subtitle-track.js" "$forcedLanguage")" || return 1

  # No track to extract, transcribe the audio instead
  if [[ $index == "" ]]; then
    local missing="no subtitle track${forcedLanguage:+ in $forcedLanguage}"
    echoerr "$input has $missing, transcribing its audio"
    audio-to-srt "$input" "$output" "$language"
    return
  fi

  local trackLanguage="$(print -r -- "$tracks" | jq --raw-output ".[$index].language")"
  local trackTitle="$(print -r -- "$tracks" | jq --raw-output ".[$index].title")"
  echoerr "Using subtitle track $trackLanguage ${trackTitle:+($trackTitle)}"

  ffmpeg \
    -loglevel error \
    -y \
    -i "$input" \
    -map "0:s:$index" \
    -c:s srt \
    "$output"
}
