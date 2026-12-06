# Delete cached TTS files so studio-pack-generator regenerates them
# Usage: deleteCachedTts <packDirectory>
function deleteCachedTts() {
  setopt local_options bare_glob_qual
  local packDirectory=$1

  local files=(
    "$packDirectory"/**/*-generated.item.mp3(N)
    "$packDirectory"/**/*-generated.item.wav(N)
  )
  if [[ ${#files} -gt 0 ]]; then
    rm --force $files
  fi
}
