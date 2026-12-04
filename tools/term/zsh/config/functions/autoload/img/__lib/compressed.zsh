# Read and write the mark that flags an image as already compressed by img-min
# Sourced by helpers, never called from the shell. The mark is a Comment, and its value lives only here.
# Usage:
# $ source compressed.zsh
# $ hasCompressedMark image.png      # Returns 0 if marked, 1 otherwise
# $ addCompressedMark image.png      # Overwrites the file with the mark added
# $ removeCompressedMark image.png   # Clears the mark, and keeps any other Comment

COMPRESSED_MARK="oroshi_compressed"

# Return 0 if the file carries the mark
function hasCompressedMark() {
  setopt local_options err_return

  local filepath="$1"
  local comment="$(exiftool -s3 -Comment "$filepath")"
  [[ "$comment" == "$COMPRESSED_MARK" ]]
}

# Flag the file as already compressed, by adding a metadata comment
function addCompressedMark() {
  setopt local_options err_return

  local filepath="$1"
  exiftool \
    -quiet \
    -overwrite_original \
    -Comment="$COMPRESSED_MARK" \
    "$filepath"
}

# Clear the mark, only when the Comment is ours
function removeCompressedMark() {
  setopt local_options err_return

  local filepath="$1"

  # Nothing to remove if the file is not marked
  hasCompressedMark "$filepath" || return 0

  exiftool \
    -quiet \
    -overwrite_original \
    -Comment= \
    "$filepath"
}
