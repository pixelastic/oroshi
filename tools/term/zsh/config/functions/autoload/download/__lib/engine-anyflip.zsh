# Engine for anyflip.com, run by the anyflip-downloader script
# Sourced by helpers, never called from the shell.
# Usage:
# $ source engine-anyflip.zsh
# $ dl-engine-anyflip-run "https://anyflip.com/abc/def"

# Download the book in the current folder
function dl-engine-anyflip-run() {
  setopt local_options err_return

  anyflip-downloader "$1"
}
