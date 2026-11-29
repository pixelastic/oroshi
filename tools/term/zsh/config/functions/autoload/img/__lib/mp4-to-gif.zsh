# Render an mp4 into an animated gif
# Usage:
# $ mp4-to-gif <input> <output>
function mp4-to-gif() {
  ffmpeg \
    -loglevel error \
    -i "$1" \
    -y \
    -vf "fps=15,scale=320:-1:flags=lanczos,split[s0][s1];[s0]palettegen[p];[s1][p]paletteuse" \
    "$2"
}
