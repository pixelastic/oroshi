-- Load all icons from dist/icons.json
local distPath = vim.env.OROSHI_ROOT .. "/tools/term/zsh/config/theming/dist/icons.json"

-- Placeholder used when the build is missing: any path resolves to an empty
-- icon, so a broken build never blocks startup
local emptyIcons = setmetatable({}, {
  __index = function(self)
    return self
  end,
  __concat = function(left, right)
    return (type(left) == "string" and left or "") .. (type(right) == "string" and right or "")
  end,
  __tostring = function()
    return ""
  end,
})

O.icons = F.readJson(distPath) or emptyIcons
