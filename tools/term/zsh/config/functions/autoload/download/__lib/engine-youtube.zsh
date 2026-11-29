# Engine for youtube.com, run by the youtube-video-download script
# Sourced by helpers, never called from the shell.
# Usage:
# $ source engine-youtube.zsh
# $ dl-engine-youtube-run "https://www.youtube.com/watch?v=abc"
# $ dl-engine-youtube-command "https://www.youtube.com/watch?v=abc"   # zsh -ic 'youtube-video-download ...'
# $ dl-engine-youtube-can-run-remote   # Fails: the engine runs on the laptop only

# Print the command line that runs the engine in a background process
# The engine is a zsh function, so the command line starts an interactive zsh
function dl-engine-youtube-command() {
  setopt local_options err_return

  local inner="youtube-video-download ${(qq)1}"
  echo "zsh -ic ${(qq)inner}"
}

# Download the video in the current folder
function dl-engine-youtube-run() {
  setopt local_options err_return

  youtube-video-download "$1"
}

# Fail: the engine needs the laptop, so it cannot run on a remote host
function dl-engine-youtube-can-run-remote() {
  return 1
}
