# Engine for scribd.com, run by the scribd-pdf-download script
# Sourced by helpers, never called from the shell. Its functions are private: their names start with __dl.
# Usage:
# $ source engine-scribd.zsh
# $ __dlEngineScribdRun "https://www.scribd.com/document/123/Title"
# $ __dlEngineScribdCommand "https://www.scribd.com/document/123/Title"   # zsh -ic 'scribd-pdf-download ...'
# $ __dlEngineScribdCanRunRemote   # Fails: the engine runs on the laptop only

# Print the command line that runs the engine in a background process
# The engine is a zsh function, so the command line starts an interactive zsh
function __dlEngineScribdCommand() {
  setopt local_options err_return

  local inner="scribd-pdf-download ${(qq)1}"
  echo "zsh -ic ${(qq)inner}"
}

# Download the document in the current folder
function __dlEngineScribdRun() {
  setopt local_options err_return

  scribd-pdf-download "$1"
}

# Fail: the engine needs the laptop, so it cannot run on a remote host
function __dlEngineScribdCanRunRemote() {
  return 1
}
