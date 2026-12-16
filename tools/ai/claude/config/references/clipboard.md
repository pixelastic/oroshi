# Clipboard helpers

Use these helpers instead of raw clipboard commands.

- `clipboard-read`: Read text from the clipboard
- `clipboard-write`: Write text to the clipboard

If unsure about flags, run `<helper> --help`.

## Debugging

The session runs on Wayland, not X11. For finer debugging (MIME types, images),
use the underlying Wayland tools: `wl-paste` and `wl-copy`.

`xclip` and other X11 tools do not work here.
