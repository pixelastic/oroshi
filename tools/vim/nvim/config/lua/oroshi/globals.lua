-- O_require: Force load a specific module.
function O_require(path)
  local normalizedPath = path:gsub("/", ".")

  package.loaded[normalizedPath] = nil
  return require(normalizedPath)
end

-- Shared variables
O = {
  colors = {}, -- Mapping between color aliases and their hex values
  projects = {}, -- Mapping between projects and their colors and icons
  statusline = { -- Shared statusline info
    lsp = {},
    codecompanion = {}, -- CodeCompanion status
  },
  diagnostics = {}, -- Buffer-indexed diagnostics info
  folding = {}, -- Folding functions and helpers
  codecompanion = {}, -- Chat state
  nvimtree = {},
  highlights = {}, -- All defined highlights (for restoring defaults)
  filetypeHighlights = {}, -- Filetype-specific highlight overrides
  dependencies = { -- Mason dependencies
    treesitters = {},
    lspServers = {},
    linters = {},
    formatters = {},
  },
}

-- Shared functions
F = vim.tbl_extend(
  "force",
  {},
  -- LUA functions
  O_require("oroshi/functions/lodash/strings"),
  O_require("oroshi/functions/lodash/arrays"),
  O_require("oroshi/functions/lodash/objects"),
  O_require("oroshi/functions/lodash/types"),
  -- Tabs / Splits / Buffers / Lines / Options / Nodes
  O_require("oroshi/functions/tabs"),
  O_require("oroshi/functions/splits"),
  O_require("oroshi/functions/buffers"),
  O_require("oroshi/functions/lines"),
  O_require("oroshi/functions/options"),
  O_require("oroshi/functions/nodes"),
  -- Modes
  O_require("oroshi/functions/modes"),
  O_require("oroshi/functions/visual"),
  -- Other aspects of vim
  O_require("oroshi/functions/autocmd"),
  O_require("oroshi/functions/map"),
  O_require("oroshi/functions/highlight"),
  -- HTTP & AI
  O_require("oroshi/functions/http"),
  O_require("oroshi/functions/ai"),
  O_require("oroshi/functions/jsdoc"),
  -- Filesystem
  O_require("oroshi/functions/file"),
  O_require("oroshi/functions/git"),
  O_require("oroshi/functions/shell"),
  -- Debug
  O_require("oroshi/functions/debug"),
  O_require("oroshi/functions/hacks"),
  O_require("oroshi/functions/misc")
)
