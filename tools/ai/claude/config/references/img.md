# Image helpers

Use these helpers instead of raw `convert` and ImageMagick commands.

- `avif2png`: Convert avif files to png
- `dds2png`: Convert DDS texture files to PNG format
- `gif-is-animated`: Check if a gif is animated
- `gif-is-looping`: Check if an animated gif is looping
- `gif-min`: Compress GIF files in-place using gifsicle
- `gif2bmp`: Convert gif files to bmp
- `gif2jpg`: Convert gif files to jpg
- `gif2png`: Convert gif files to png
- `img-color-count`: Returns the number of different images in an image palette
- `img-convert`: Convert one image into another format
  (`img-convert <input> <output>`)
- `img-darken`: Darken images
- `img-dimensions`: Outputs dimensions of one image
- `img-display`: Display an image in the terminal
- `img-extract`: Extract colors and fonts from an image into a single JSON
  object
- `img-extract-colors`: Extract 6 semantic color swatches from an image via
  node-vibrant
- `img-extract-fonts`: Identify fonts in an image via the WhatFontIs API
- `img-gif-create`: Create a new GIF file, as small as possible
- `img-height`: Outputs height of one image in pixels
- `img-is-compressed`: Check if an image has already been compressed by img-min
- `img-is-grayscale`: Check if an image is only made of grayscale
- `img-is-img`: Check if the given file is a valid image file
- `img-is-jpg`: Check if the given file is a JPG
- `img-is-landscape`: Check if an image is a landscape mode (width > height)
- `img-is-png`: Check if the given file is a PNG
- `img-is-portrait`: Check if an image is a portrait mode (height > width)
- `img-jpg-create`: Create a new JPG file, as small as possible
- `img-lighten`: Lighten images
- `img-luminosity`: Change image luminosity
- `img-min`: Compress images using lossy algorithm, without reducing perceived
  quality
- `img-open`: Open an image for visualization
- `img-orientation`: Display orientation (portrait/landscape) for each image
- `img-png-create`: Create a new PNG file, as small as possible
- `img-resize`: Resize images to a specific size
- `img-svg-create`: Create a new SVG file, as small as possible
- `img-width`: Outputs width of one image in pixels
- `img2json`: Write image information into a .json file. Pass `--stdout` to
  print the JSON instead
- `jpg-min`: Compress JPG files using img-min
- `jpg2bmp`: Convert jpg files to bmp
- `jpg2gif`: Convert jpg files to gif
- `jpg2png`: Convert jpg files to png
- `mmd2png`: Convert Mermaid files to themed PNG files, next to the source
- `mmd2svg`: Convert Mermaid files to themed SVG files, next to the source
- `png-alpha-add`: Make specified color transparent in a PNG
- `png-alpha-remove`: Remove transparency by replacing with a color (default:
  white)
- `png-mask-apply`: Apply a mask on an image, like a cookie cutter
- `png-mask-create`: Invert transparency to create a mask from a PNG
- `png-min`: Compress PNG files using img-min
- `png-silhouette`: Replace all opaque pixels with a solid color, keep
  transparency
- `png-trim`: Trim any whitespace around a png
- `png2bmp`: Convert png files to bmp
- `png2gif`: Convert png files to gif
- `png2ico`: Convert png files to ico
- `png2jpg`: Convert png files to jpg
- `png2svg`: Convert png files to svg
- `svg2gif`: Convert svg files to gif
- `svg2jpg`: Convert svg files to jpg
- `svg2png`: Convert svg files to png
- `tif2jpg`: Convert tif files to jpg
- `url2img`: Take a screenshot of a website and save it as a PNG file
- `webp2png`: Convert webp files to png

If unsure about flags, run `<helper> --help`.
