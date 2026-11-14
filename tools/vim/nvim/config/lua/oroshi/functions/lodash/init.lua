-- Merges every lodash/<name>.lua helper file into one table keyed by file name
local root = vim.fs.dirname(debug.getinfo(1, "S").source:sub(2))

local helpers = {}
for _, file in ipairs(vim.fn.sort(vim.fn.readdir(root, [[v:val =~ '\.lua$' && v:val != 'init.lua']]))) do
  local name = file:gsub("%.lua$", "")
  helpers[name] = O_require("oroshi/functions/lodash/" .. name)
end

return helpers
