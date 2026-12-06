local M = {}
local codeQuality = O_require("oroshi/plugins/helpers/code-quality")

M.onFiletype = function()
  -- Split words on dashes
  F.updateBufferOption("iskeyword", "@,48-57,_,192-255")
end

-- Configure linter if not already configured
M.configureLinter = function(lint)
  lint.linters.oroshi_css_lint = {
    cmd = "bin-zsh",
    stdin = false,
    args = { "css-lint", "--json" },
    ignore_exitcode = true,
    parser = codeQuality.lintParser,
  }
end

M.configureFormatter = function(conform)
  conform.formatters.oroshi_css_fix = {
    command = "bin-zsh",
    stdin = true,
    args = { "css-fix", "--piped", "--filepath", "$FILENAME" },
    exit_codes = { 0, 1 },
  }
end

return M
