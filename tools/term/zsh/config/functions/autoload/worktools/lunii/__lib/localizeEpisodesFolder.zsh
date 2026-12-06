# Replace English labels in the episodes folder with French assets
# studio-pack-generator creates "Choose your story" with English mp3/png even with --lang fr
# Usage: localizeEpisodesFolder <packDirectory>
function localizeEpisodesFolder() {
  setopt local_options err_return

  local packDirectory=$1
  local episodesDirectory="$packDirectory/Choose your story"
  local assetsDirectory="${functions_source[localizeEpisodesFolder]:A:h}/../__assets"

  # No episodes folder yet
  [[ ! -d "$episodesDirectory" ]] && return 0

  \cp "$assetsDirectory/choisis-ton-histoire.mp3" "$episodesDirectory/0-item.mp3"
  \cp "$assetsDirectory/choisis-ton-histoire.png" "$episodesDirectory/0-item.png"
}
