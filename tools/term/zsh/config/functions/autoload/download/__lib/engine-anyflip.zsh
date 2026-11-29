# Engine for anyflip.com, run by the anyflip-downloader script
# Sourced by helpers, never called from the shell.
# Usage:
# $ source engine-anyflip.zsh
# $ dl-engine-anyflip-run "https://anyflip.com/abc/def"
# $ dl-engine-anyflip-command "https://anyflip.com/abc/def"   # anyflip-downloader 'https://anyflip.com/abc/def'
# $ dl-engine-anyflip-can-run-remote   # Fails: the engine runs on the laptop only

# Print the command line that runs the engine in a background process
function dl-engine-anyflip-command() {
  setopt local_options err_return

  echo "anyflip-downloader ${(qq)1}"
}

# Download the book in the current folder
function dl-engine-anyflip-run() {
  setopt local_options err_return

  anyflip-downloader "$1"
}

# Fail: the engine needs the laptop, so it cannot run on a remote host
function dl-engine-anyflip-can-run-remote() {
  return 1
}
