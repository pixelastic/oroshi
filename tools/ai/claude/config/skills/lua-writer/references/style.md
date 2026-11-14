# Lua Style

`stylua` handles indentation, quotes and layout. `selene` handles unused
variables. Do not restate their rules.

## Essentials

Follow the universal rules in
[code-writer style](../../code-writer/references/style.md).

## Module shape

Declare `local M = {}`, add each function as a field, and end with `return M`.

```lua
local M = {}

-- isTestFile: Check if the path is a busted spec
M.isTestFile = function(path)
  return F.endsWith(path, "_spec.lua")
end

return M
```

Modules in `oroshi/functions/` are the exception: they return a table literal,
which `globals.lua` merges into `F`.

Helpers in `oroshi/functions/lodash/` are a second exception: each file returns
a single function, and `lodash/init.lua` merges the files by name.

## Naming

- Use camelCase for functions, fields and local variables
  (`hasGoTemplateSyntax`, `lintParser`)
- Name a file after the single thing it exports (`hasGoTemplateSyntax.lua`)

## Loading modules

Use `O_require("oroshi/path/to/module")` instead of `require`. It clears
`package.loaded` first, so `<F2>` reloads the config with the latest edits.

Use `/` in the path. `O_require` converts it to `.`.

## Globals

- `F` holds the shared helper functions. Check it before writing a helper or
  calling `vim.*` directly.
- `O` holds the shared state (colors, projects, statusline, dependencies). Main
  fields: `colors`, `projects`, `statusline`, `diagnostics`, `highlights`,
  `dependencies`. Add a new field to `O` in `oroshi/globals.lua`, with a
  comment.

Main `F` helpers:

| Domain      | Helpers                                                                        |
| ----------- | ------------------------------------------------------------------------------ |
| Collections | `each`, `map`, `filter`, `find`, `some`, `compact`, `concat`, `uniq`, `sortBy` |
| Strings     | `split`, `join`, `trim`, `startsWith`, `endsWith`, `replace`                   |
| Files       | `absolute`, `basename`, `dirname`, `exists`, `glob`, `readFile`, `readJson`    |
| Vim         | `nmap`, `imap`, `vmap`, `autocmd`, `onRead`, `onWrite`, `ftset`, `ftplugin`    |

Read `oroshi/functions/` for the full list.

## Comments

Follow [Comments](./comments.md). Write comments with `--`. Document a function
with a `-- name: Summary` line above it, and an `-- Ex: input -> output` line
when an example helps.
