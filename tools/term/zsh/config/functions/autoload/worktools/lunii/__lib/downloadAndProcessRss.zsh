# Read an RSS and download all podcasts
# Generate Speech-To-Text titles
# DO NOT Generate images
# DO NOT Build final .zip
# Usage: downloadAndProcessRss <url>
function downloadAndProcessRss() {
  local url=$1

  # Split in two lines, so a missing secret stops the script
  # zsh-lint disable=noSplitLocal
  local apiKey
  apiKey="$(secret-read OPENAI_API_KEY_PERSO)"

  studio-pack-generator \
    --skip-zip-generation \
    --skip-image-convert \
    --use-open-ai-tts \
    --open-ai-api-key "$apiKey" \
    --open-ai-voice nova \
    --lang fr \
    --rss-split-length 9999 \
    --rss-episode-numbers \
    --rss-use-image-as-thumbnail \
    --output-folder . \
    "$url"
}
