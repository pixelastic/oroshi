# Trace a png into a multi-color svg
# Usage:
# $ png-to-svg <input> <output>
function png-to-svg() {
  vtracer \
    --input "$1" \
    --output "$2" \
    --colormode color \
    --mode spline \
    --color_precision 5 \
    --gradient_step 64 \
    --filter_speckle 8
}
