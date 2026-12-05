# Second pass: repack the folder into a proper Studio zip
# Usage: repackAsZip <packDirectory>
function repackAsZip() {
  local packDirectory=$1

  studio-pack-generator \
    --skip-audio-convert \
    --skip-image-convert \
    --skip-audio-item-gen \
    --skip-image-item-gen \
    --skip-extract-image-from-mp-3 \
    --output-folder . \
    "$packDirectory"
}
