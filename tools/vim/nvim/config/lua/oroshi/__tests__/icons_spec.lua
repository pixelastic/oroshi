describe("oroshi/icons", function()
  local originalRoot
  local originalIcons
  local rootPath

  -- writeIcons: Write the icons.json file the loader reads from the fake root
  local function writeIcons(content)
    local distPath = rootPath .. "/tools/term/zsh/config/theming/dist"
    vim.fn.mkdir(distPath, "p")
    vim.fn.writefile({ content }, distPath .. "/icons.json")
  end

  before_each(function()
    originalRoot = vim.env.OROSHI_ROOT
    originalIcons = O.icons
    rootPath = vim.fn.tempname()
    vim.env.OROSHI_ROOT = rootPath
  end)

  after_each(function()
    vim.env.OROSHI_ROOT = originalRoot
    O.icons = originalIcons
    vim.fn.delete(rootPath, "rf")
  end)

  it("exposes the content of icons.json as O.icons", function()
    writeIcons('{"nvim": {"statusline": {"encoding": "enc"}}}')

    O_require("oroshi/icons")

    assert.are.same({ nvim = { statusline = { encoding = "enc" } } }, O.icons)
  end)

  it("falls back to an empty table when icons.json is missing", function()
    O_require("oroshi/icons")

    assert.are.same({}, O.icons)
  end)
end)
