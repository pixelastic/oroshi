describe("oroshi/functions/lines", function()
  local original = { "first", "second", "third", "fourth" }

  -- reset: Restore the original lines and put the cursor on the first line
  local function reset(scratch)
    vim.api.nvim_buf_set_lines(scratch.bufnr, 0, -1, false, original)
    F.moveTo(1)
  end

  describe("line", function()
    local scratch = scratchBuffer(original)

    before_each(function()
      reset(scratch)
    end)

    local cases = {
      { title = "reads the first line", input = { 1 }, expected = "first" },
      { title = "reads a line in the middle", input = { 3 }, expected = "third" },
      { title = "reads the last line", input = { 4 }, expected = "fourth" },
      { title = "returns nil past the end", input = { 5 }, expected = nil },
    }

    it_each(cases, function(case)
      local actual = F.line(unpack(case.input))

      assert.are.equal(case.expected, actual)
    end)

    it("defaults to the cursor line", function()
      F.moveTo(2)

      local actual = F.line()

      assert.are.equal("second", actual)
    end)

    it("reads from the given buffer", function()
      local actual = F.line(2, scratch.bufnr)

      assert.are.equal("second", actual)
    end)
  end)

  describe("lineCount", function()
    local scratch = scratchBuffer(original)

    it("counts the lines of the current buffer", function()
      local actual = F.lineCount()

      assert.are.equal(4, actual)
    end)

    it("counts the lines of the given buffer", function()
      local actual = F.lineCount(scratch.bufnr)

      assert.are.equal(4, actual)
    end)

    it("counts an empty buffer as one line", function()
      local emptyBuffer = vim.api.nvim_create_buf(false, true)

      local actual = F.lineCount(emptyBuffer)

      vim.api.nvim_buf_delete(emptyBuffer, { force = true })
      assert.are.equal(1, actual)
    end)
  end)

  describe("forEachLine", function()
    local scratch = scratchBuffer(original)

    it("calls the callback with number and content in order", function()
      local actual = {}

      F.forEachLine(function(number, content)
        table.insert(actual, { number, content })
      end)

      assert.are.same({ { 1, "first" }, { 2, "second" }, { 3, "third" }, { 4, "fourth" } }, actual)
    end)

    it("walks the given buffer", function()
      local actual = {}

      F.forEachLine(function(number)
        table.insert(actual, number)
      end, scratch.bufnr)

      assert.are.same({ 1, 2, 3, 4 }, actual)
    end)
  end)

  describe("addLines", function()
    local scratch = scratchBuffer(original)

    before_each(function()
      reset(scratch)
    end)

    local cases = {
      {
        title = "inserts a string before the given line",
        input = { "new", 2 },
        expected = { "first", "new", "second", "third", "fourth" },
      },
      {
        title = "splits a string on newlines",
        input = { "a\nb", 3 },
        expected = { "first", "second", "a", "b", "third", "fourth" },
      },
      {
        title = "inserts a list of lines",
        input = { { "a", "b" }, 1 },
        expected = { "a", "b", "first", "second", "third", "fourth" },
      },
      {
        title = "appends after the last line",
        input = { "new", 5 },
        expected = { "first", "second", "third", "fourth", "new" },
      },
    }

    it_each(cases, function(case)
      F.addLines(unpack(case.input))

      local actual = F.lines(scratch.bufnr)

      assert.are.same(case.expected, actual)
    end)

    it("defaults to the cursor line", function()
      F.moveTo(3)

      F.addLines("new")

      local actual = F.lines(scratch.bufnr)

      assert.are.same({ "first", "second", "new", "third", "fourth" }, actual)
    end)

    it("writes to the given buffer", function()
      local otherBuffer = vim.api.nvim_create_buf(false, true)

      F.addLines("new", 1, otherBuffer)

      local actual = F.lines(otherBuffer)

      vim.api.nvim_buf_delete(otherBuffer, { force = true })
      assert.are.same({ "new", "" }, actual)
    end)

    it("leaves the current buffer untouched when writing to another", function()
      local otherBuffer = vim.api.nvim_create_buf(false, true)

      F.addLines("new", 1, otherBuffer)

      local actual = F.lines(scratch.bufnr)

      vim.api.nvim_buf_delete(otherBuffer, { force = true })
      assert.are.same(original, actual)
    end)
  end)

  describe("replaceLines", function()
    local scratch = scratchBuffer(original)

    before_each(function()
      reset(scratch)
    end)

    local cases = {
      {
        title = "replaces one line given a number",
        input = { "new", 2 },
        expected = { "first", "new", "third", "fourth" },
      },
      {
        title = "replaces a range",
        input = { "new", { 2, 3 } },
        expected = { "first", "new", "fourth" },
      },
      {
        title = "ends the range at the start when the end is missing",
        input = { "new", { 2 } },
        expected = { "first", "new", "third", "fourth" },
      },
      {
        title = "splits a string on newlines",
        input = { "a\nb", 1 },
        expected = { "a", "b", "second", "third", "fourth" },
      },
      {
        title = "replaces with a list of lines",
        input = { { "a", "b", "c" }, { 1, 2 } },
        expected = { "a", "b", "c", "third", "fourth" },
      },
      {
        title = "deletes the range when given no lines",
        input = { {}, { 2, 3 } },
        expected = { "first", "fourth" },
      },
    }

    it_each(cases, function(case)
      F.replaceLines(unpack(case.input))

      local actual = F.lines(scratch.bufnr)

      assert.are.same(case.expected, actual)
    end)

    it("defaults to the cursor line", function()
      F.moveTo(4)

      F.replaceLines("new")

      local actual = F.lines(scratch.bufnr)

      assert.are.same({ "first", "second", "third", "new" }, actual)
    end)

    it("writes to the given buffer", function()
      local otherBuffer = vim.api.nvim_create_buf(false, true)

      F.replaceLines("new", 1, otherBuffer)

      local actual = F.lines(otherBuffer)

      vim.api.nvim_buf_delete(otherBuffer, { force = true })
      assert.are.same({ "new" }, actual)
    end)

    it("leaves the current buffer untouched when writing to another", function()
      local otherBuffer = vim.api.nvim_create_buf(false, true)

      F.replaceLines("new", 1, otherBuffer)

      local actual = F.lines(scratch.bufnr)

      vim.api.nvim_buf_delete(otherBuffer, { force = true })
      assert.are.same(original, actual)
    end)
  end)

  describe("indent", function()
    local scratch = scratchBuffer(original)

    before_each(function()
      reset(scratch)
      vim.bo[scratch.bufnr].expandtab = true
      vim.bo[scratch.bufnr].shiftwidth = 2
      vim.bo[scratch.bufnr].indentexpr = "2"
    end)

    it("indents the cursor line by default", function()
      F.moveTo(2)

      F.indent()

      local actual = F.lines(scratch.bufnr)

      assert.are.same({ "first", "  second", "third", "fourth" }, actual)
    end)

    it("indents the given line", function()
      F.indent(3)

      local actual = F.lines(scratch.bufnr)

      assert.are.same({ "first", "second", "  third", "fourth" }, actual)
    end)

    it("indents a range", function()
      F.indent(2, 3)

      local actual = F.lines(scratch.bufnr)

      assert.are.same({ "first", "  second", "  third", "fourth" }, actual)
    end)
  end)
end)
