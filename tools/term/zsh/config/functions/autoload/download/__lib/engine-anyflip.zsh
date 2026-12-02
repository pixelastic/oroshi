# Engine for anyflip.com, run by the anyflip-downloader script
# Sourced by helpers, never called from the shell. Its functions are private: their names start with __dl.
# Usage:
# $ source engine-anyflip.zsh
# $ __dlEngineAnyflipRun "https://anyflip.com/abc/def"
# $ __dlEngineAnyflipCommand "https://anyflip.com/abc/def"   # anyflip-downloader 'https://anyflip.com/abc/def'
# $ __dlEngineAnyflipCanRunRemote   # Fails: the engine runs on the laptop only

# Print the command line that runs the engine in a background process
function __dlEngineAnyflipCommand() {
  setopt local_options err_return

  echo "anyflip-downloader ${(qq)1}"
}

# Download the book in the current folder
function __dlEngineAnyflipRun() {
  setopt local_options err_return

  anyflip-downloader "$1"
}

# Fail: the engine needs the laptop, so it cannot run on a remote host
function __dlEngineAnyflipCanRunRemote() {
  return 1
}
