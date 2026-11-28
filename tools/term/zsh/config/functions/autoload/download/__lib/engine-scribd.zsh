# Engine for scribd.com, run by the scribd-pdf-download script
# Sourced by helpers, never called from the shell.
# Usage:
# $ source engine-scribd.zsh
# $ dl-engine-scribd-run "https://www.scribd.com/document/123/Title"

# Download the document in the current folder
function dl-engine-scribd-run() {
  setopt local_options err_return

  scribd-pdf-download "$1"
}
