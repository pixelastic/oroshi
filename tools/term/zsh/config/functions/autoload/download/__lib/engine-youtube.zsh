# Engine for youtube.com, run by the youtube-video-download script
# Sourced by helpers, never called from the shell.
# Usage:
# $ source engine-youtube.zsh
# $ dl-engine-youtube-run "https://www.youtube.com/watch?v=abc"

# Download the video in the current folder
function dl-engine-youtube-run() {
  setopt local_options err_return

  youtube-video-download "$1"
}
