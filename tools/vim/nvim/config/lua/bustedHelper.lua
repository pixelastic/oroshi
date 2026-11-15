-- Loaded by busted before every spec: makes F, O, O_require, it_each and
-- scratchBuffer available
require("oroshi.globals")

-- it_each: Generate one `it` per case, named after case.title
-- Must be called from a describe block
function it_each(cases, callback)
  local busted = require("busted")
  for _, case in ipairs(cases) do
    busted.it(case.title, function()
      callback(case)
    end)
  end
end

-- scratchBuffer: Hold a scratch buffer with `lines` for the enclosing describe
-- Call it in the describe body, not in a hook. It registers its own
-- lazy_setup (create the buffer and make it current) and lazy_teardown (delete it)
-- Returns a handle whose `bufnr` is set once the describe block starts:
--   describe("reads the buffer", function()
--     local scratch = scratchBuffer({ "first line", "second line" })
--     it("sees the lines", function()
--       assert.are.same({ "first line" }, vim.api.nvim_buf_get_lines(scratch.bufnr, 0, 1, false))
--     end)
--   end)
function scratchBuffer(lines)
  local busted = require("busted")
  local handle = {}

  busted.lazy_setup(function()
    handle.bufnr = vim.api.nvim_create_buf(false, true)
    vim.api.nvim_buf_set_lines(handle.bufnr, 0, -1, false, lines)
    vim.api.nvim_set_current_buf(handle.bufnr)
  end)

  busted.lazy_teardown(function()
    vim.api.nvim_buf_delete(handle.bufnr, { force = true })
  end)

  return handle
end
