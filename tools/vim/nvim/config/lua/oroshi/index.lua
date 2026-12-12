-- Globals (O_require is not defined yet, so force the reload by hand)
package.loaded["oroshi.globals"] = nil
require("oroshi/globals")

-- Icons
O_require("oroshi/icons")

-- Colorscheme
O_require("oroshi/colorscheme")

-- Keybindings
O_require("oroshi/keybindings")

-- UI
O_require("oroshi/ui/commandline")
O_require("oroshi/ui/completion")
O_require("oroshi/ui/folding")
O_require("oroshi/ui/macro")
O_require("oroshi/ui/search")
O_require("oroshi/ui/statusline")
O_require("oroshi/ui/tabline")

-- Config
O_require("oroshi/display")
O_require("oroshi/disk")

-- Filetypes
O_require("oroshi/on-write")
local vimConfigFolder = vim.env.OROSHI_ROOT .. "/tools/vim/nvim/config/lua/oroshi"
local filetypePaths = F.glob("./filetypes/*.lua", {
  cwd = vimConfigFolder,
})
F.each(filetypePaths, function(filetypePath)
  local filetype = F.filename(filetypePath)
  local module = O_require("oroshi.filetypes." .. filetype)

  -- Always fired
  if module.onInit then
    module.onInit()
  end

  -- Fired only when the specific filetype is loaded
  if module.onFiletype then
    F.ftplugin(filetype, module.onFiletype)

    -- if .filetypeAliases is defined, apply the same onFiletype to the aliases
    F.each(module.filetypeAliases or {}, function(aliasName)
      F.ftplugin(aliasName, module.onFiletype)
    end)
  end
end)

-- Plugins
-- Any config stored in plugins will NOT be reloaded when pressing <F2>, you
-- need a hard reload for that
require("oroshi/lazy")
