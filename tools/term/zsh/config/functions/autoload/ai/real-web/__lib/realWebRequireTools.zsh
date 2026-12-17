# Fail with a clear message when Xvfb or dev-browser is not installed
# Sourced by real-web scripts, never called from the shell.
# Usage:
# $ source realWebRequireTools.zsh
# $ realWebRequireTools real-web-start   # Name of the calling script, for the message
function realWebRequireTools() {
  setopt local_options err_return

  local caller="$1"

  if (( ! $+commands[Xvfb] && ! $+functions[Xvfb] )); then
    echoerr "$caller: Xvfb is not installed. Install the xvfb package"
    return 1
  fi

  if (( ! $+commands[dev-browser] && ! $+functions[dev-browser] )); then
    echoerr "$caller: dev-browser is not installed. Run tools/ai/dev-browser/install"
    return 1
  fi
}
