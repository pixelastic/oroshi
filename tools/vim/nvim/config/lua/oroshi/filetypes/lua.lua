local M = {}
local codeQuality = require("oroshi/plugins/helpers/code-quality")

M.onFiletype = function()
  local bufferId = F.bufferId()
  F.imap("$ù", "F.warn()<Left>", "Debug window", { buffer = bufferId })
end

M.configureLsp = function()
  local helper = O_require("oroshi/plugins/helpers/code-quality")
  -- Check .luarc.json for details of the exact config. This applies only to
  -- .lua files used to configure Neovim.
  helper.configureLspServer("lua_ls", {})
end

M.configureLinter = function(lint)
  lint.linters.oroshi_lua_lint = {
    cmd = "bin-zsh",
    args = { "lua-lint", "--json" },
    stdin = false,
    ignore_exitcode = true,
    parser = codeQuality.lintParser,
  }
end

M.configureFormatter = function(conform)
  conform.formatters.oroshi_lua_fix = {
    command = "bin-zsh",
    stdin = false,
    args = function(_, ctx)
      return { "lua-fix", "$FILENAME", "--original-path", F.bufferName(ctx.buf) }
    end,
  }
end

return M
