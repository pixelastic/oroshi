# Lua helpers

Use these helpers instead of raw `lua` tooling commands.

- `lua-fix`: Fix Lua files by applying stylua formatting
- `lua-lint`: Lint one or more Lua files or directories
- `lua-lint-custom`: Run custom rules on Lua files, output violations as a
  unified JSON array
- `lua-lint-selene`: Wrap selene linter, output violations as a unified JSON
  array
- `lua-test`: Run busted specs (through nvim -l) for the given files or
  directories
- `lua-test-path`: Given a path to a Lua file, return the path to its spec file
  if one exists
- `lua-test-token-saving`: Run lua-test with output reduced to failures only

If unsure about flags, run `<helper> --help`.
