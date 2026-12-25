# Conversion Helpers

A conversion helper reads a local file and writes a new file in another format.
All conversion helpers share one loop, `convert-run`, so they all validate,
skip, overwrite and fail in the same way. This file holds the rules that every
helper follows.

## Vocabulary

- **Helper `x2y`** (`avi2mp4`): a public autoloaded function. It reads a file
  and writes a file with a new extension.
- **Converter function `x-to-y`** (`avi-to-mp4`): a function defined inside the
  helper file. It converts one input into one output path.
- **Domain wrapper** (`img-convert`, `video-convert`, `audio-convert`): a
  command that takes `<input> <output>` for one domain.
- **`convert-run`**: the domain-agnostic loop. It takes the name of a converter
  function, then the arguments of the helper.

## Shape of a helper

A helper is one file. It defines its converter function, then passes it to
`convert-run`. Move a converter function to `__lib/` only when several helpers
share it.

### Common case: call a domain wrapper

```zsh
# Convert avi files to mp4
# Usage:
# $ avi2mp4 ./*.avi
source help-check || return 0
setopt local_options err_return

# Usage: avi-to-mp4 <input> <output>
function avi-to-mp4() {
  video-convert "$1" "$2"
}
convert-run avi-to-mp4 "$@"
```

### Specific case: call the binary directly

Call the binary when the wrapper defaults do not fit, or when the domain has no
wrapper. A helper with its own flags parses and removes them before it calls
`convert-run`. The converter function reads the resulting local variables.

```zsh
# Extract the text of pdf files into txt files
# Usage:
# $ pdf2txt ./*.pdf
# $ pdf2txt --keepLayout ./file.pdf   # Keep the page layout
source help-check || return 0
setopt local_options err_return
zparseopts -E -D \
  -keepLayout=flagKeepLayout

local isKeepLayout=${#flagKeepLayout}

# Usage: pdf-to-txt <input> <output>
function pdf-to-txt() {
  local pdftotextArgs=()
  [[ $isKeepLayout == "1" ]] && pdftotextArgs+=('-layout')

  pdftotext $pdftotextArgs "$1" "$2"
}
convert-run pdf-to-txt "$@"
```

## The `convert-run` contract

### Inputs

- The function name gives the source and target extensions: `avi-to-mp4` reads
  `.avi` files and writes `.mp4` files.
- `any` as source means no extension filter. The converter function then checks
  its own input.
- The extension match ignores case.
- A helper accepts several inputs. No input is an error.
- `convert-run` validates every input before it converts the first one. A typo
  converts nothing.
- `convert-run` never modifies a source file.

### Outputs

- The output goes next to the source, with the target extension.
- `convert-run` skips an existing output, unless `-f` / `--force` is passed. A
  skip is not a failure.
- `--output <path>` chooses the output path. It takes one input only, and the
  path must have the target extension.

### Failures

- The converter function writes into a temporary file next to the output. That
  file keeps the target extension. `convert-run` renames it when the conversion
  succeeds.
- When a conversion fails, `convert-run` removes the temporary file, stops the
  batch and exits with code 1. No partial output stays.

### Text on stdout

`--stdout` prints the result instead of writing it.

- It works for text targets only: `json`, `yml`, `csv`, `txt`, `md`, `html`,
  `svg`, `srt` and `vtt`.
- It takes one input only.
- `convert-run` refuses it together with `--output`.
- It writes no file.
- It prints nothing when the conversion fails.

## Multiple outputs

Use `convert-run --multiple` when one input can produce several files. The
converter function then receives a temporary directory instead of an output
path, and writes its files there.

| The converter produces | Result next to the source                             |
| ---------------------- | ----------------------------------------------------- |
| One file               | `<name>.<ext>`                                        |
| Several files          | `<name>/<name>-01.<ext>`, `<name>/<name>-02.<ext>`, … |

- An existing folder or file means skip, unless `--force` is passed.
- `--force` removes only the files that match `<name>-<number>.<ext>`, and only
  after a successful conversion. All other files stay.
- `convert-run` refuses `--output` and `--stdout`.

## Domain wrappers

A domain wrapper takes `<input> <output>`: one file, no flags. It has sane
defaults. A helper that needs other settings calls the binary instead.

- `img-convert` runs ImageMagick. It has no conversion table and no batch loop.
  It removes the compressed mark from each new image, so `img-min` can compress
  it. A caller that needs a JPG uses the matching `x2jpg` helper, as the Bluesky
  image preparation does.
- `video-convert` produces H.264 (`yuv420p`) video and AAC audio for an MP4
  output, so browsers play it.
- `audio-convert` holds the common audio cases.

PDF and ebook conversions have no wrapper. Calibre already provides
`ebook-convert`.

## Naming

- A public helper is named `x2y`: `avi2mp4`, `png2svg`, `svg2png`.
- Its converter function is named `x-to-y`: `avi-to-mp4`.

## Special cases

- `jsonc2json` writes a file by default, like every helper. A caller that wants
  the text passes `--stdout`.
- `img2json` and `mp32json` are conversion helpers, and follow the same rules.
- `json-to-stylish` is a private function that the linters use. It is not a
  public helper.
- `url2host` and `filesize2bytes` convert a value, not a file. They keep their
  names, and these rules do not apply to them.

These rules also do not apply to:

- `url2img`, `txt2svg`, `rss2lunii` and `mic2txt`: the input is not a local file
  to convert.
- Compression and editing helpers, such as `mp4-min`, `video-compress-mobile`
  and `img-min`.

## Tests

- Tests check external behaviour: files produced, exit code and stdout.
- The `convert-run` tests cover every contract rule, with trivial converter
  functions.
- Each helper has one smoke test.
- Each domain wrapper has one test per default.
