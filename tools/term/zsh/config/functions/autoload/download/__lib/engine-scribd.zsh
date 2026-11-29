# Engine for scribd.com, run by the scribd-pdf-download script
# Sourced by helpers, never called from the shell.
# Usage:
# $ source engine-scribd.zsh
# $ dl-engine-scribd-run "https://www.scribd.com/document/123/Title"
# $ dl-engine-scribd-command "https://www.scribd.com/document/123/Title"   # zsh -ic 'scribd-pdf-download ...'
# $ dl-engine-scribd-can-run-remote   # Fails: the engine runs on the laptop only

# Print the command line that runs the engine in a background process
# The engine is a zsh function, so the command line starts an interactive zsh
function dl-engine-scribd-command() {
  setopt local_options err_return

  local inner="scribd-pdf-download ${(qq)1}"
  echo "zsh -ic ${(qq)inner}"
}

# Download the document in the current folder
function dl-engine-scribd-run() {
  setopt local_options err_return

  scribd-pdf-download "$1"
}

# Fail: the engine needs the laptop, so it cannot run on a remote host
function dl-engine-scribd-can-run-remote() {
  return 1
}
