# Engine for youtube.com, run by the youtube-video-download script
# Sourced by helpers, never called from the shell. Its functions are private: their names start with __dl.
# Usage:
# $ source engine-youtube.zsh
# $ __dlEngineYoutubeRun "https://www.youtube.com/watch?v=abc"
# $ __dlEngineYoutubeCommand "https://www.youtube.com/watch?v=abc"   # zsh -ic 'youtube-video-download ...'
# $ __dlEngineYoutubeCanRunRemote   # Fails: the engine runs on the laptop only

# Print the command line that runs the engine in a background process
# The engine is a zsh function, so the command line starts an interactive zsh
function __dlEngineYoutubeCommand() {
  setopt local_options err_return

  local inner="youtube-video-download ${(qq)1}"
  echo "zsh -ic ${(qq)inner}"
}

# Download the video in the current folder
function __dlEngineYoutubeRun() {
  setopt local_options err_return

  youtube-video-download "$1"
}

# Fail: the engine needs the laptop, so it cannot run on a remote host
function __dlEngineYoutubeCanRunRemote() {
  return 1
}
