-- Load all icons from dist/icons.json
local distPath = vim.env.OROSHI_ROOT .. "/tools/term/zsh/config/theming/dist/icons.json"
O.icons = F.readJson(distPath) or {}
