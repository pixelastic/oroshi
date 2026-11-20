# Constants shared by the text-ansi-link helpers
# Sourced by helpers, never called from the shell
# Usage:
# $ source ansi-link.zsh

# OSC 8 sequences that wrap a hyperlink
local OSC_OPEN=$'\033]8;;'
local OSC_END=$'\033\134'
local OSC_CLOSE="${OSC_OPEN}${OSC_END}"

# Markers look like SGR sequences, so column and text-truncate skip them
local MARKER_END=$'\033[9999m'
local MARKER_FIRST_ID=1000
