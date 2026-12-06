# Google Slides helpers

Use these helpers instead of the Google MCP server.

- `gslide-deck-create`: Create a Google Slides Deck, and print it as JSON with
  its Slides
- `gslide-deck-delete`: Put a Google Slides Deck in the Drive trash by its URL
  or ID, and print it as JSON
- `gslide-deck-download`: Download a Google Slides Deck as a PDF by the URL or
  ID of the Deck, and print the path of the file
- `gslide-deck-move`: Move a Google Slides Deck to another Drive folder, and
  print it as JSON
- `gslide-deck-read`: Read a Google Slides Deck by its URL or ID, and print it
  as JSON with its Slides
- `gslide-deck-rename`: Rename a Google Slides Deck by its URL or ID, and print
  it as JSON
- `gslide-deck-search`: Search the Google Slides Decks of the whole Drive by
  title, and print them as JSON
- `gslide-slide-create`: Add a blank Slide to a Google Slides Deck by the URL or
  ID of the Deck, and print it as JSON
- `gslide-slide-delete`: Delete one Slide of a Google Slides Deck by the URL or
  ID of the Deck, and print its slideId as JSON
- `gslide-slide-download`: Download one Slide of a Google Slides Deck as a PNG
  by the URL or ID of the Deck, and print the path of the file
- `gslide-slide-list`: List the Slides of a Google Slides Deck as a colored
  table, one row per Slide
- `gslide-slide-list-raw`: List the Slides of a Google Slides Deck, in order,
  for machine consumption
- `gslide-slide-move`: Move one Slide of a Google Slides Deck by the URL or ID
  of the Deck, and print its slideId and new slideIndex as JSON
- `gslide-slide-read`: Read one Slide of a Google Slides Deck by the URL or ID
  of the Deck, and print it as JSON

If unsure about flags, run `<helper> --help`.
