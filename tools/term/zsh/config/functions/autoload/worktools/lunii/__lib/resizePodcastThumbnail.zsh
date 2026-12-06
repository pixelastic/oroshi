# Fit+pad pack-level images to exactly 320x240 with black padding
# Handles thumbnail and 0-item at the pack root
# Usage: resizePodcastThumbnail <packDirectory>
function resizePodcastThumbnail() {
  local packDirectory=$1

  local images=(
    "$packDirectory"/thumbnail.png(N)
    "$packDirectory"/thumbnail.jpeg(N)
    "$packDirectory"/thumbnail.jpg(N)
    "$packDirectory"/0-item.png(N)
    "$packDirectory"/0-item.jpeg(N)
    "$packDirectory"/0-item.jpg(N)
  )

  for img in "${images[@]}"; do
    local dimensions=$(img-dimensions "$img")
    [[ "$dimensions" == "320x240" ]] && continue

    resizeToLunii "$img"
  done

  # Clean up source JPEGs that now have a PNG
  for jpeg in "$packDirectory"/thumbnail.jpeg(N) "$packDirectory"/thumbnail.jpg(N) \
    "$packDirectory"/0-item.jpeg(N) "$packDirectory"/0-item.jpg(N); do
    [[ -f "${jpeg:r}.png" ]] && rm --force "$jpeg"
  done
}
