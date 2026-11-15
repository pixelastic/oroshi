describe("oroshi/functions/nodes", function()
  -- Lines are not indented, so the node at column 0 is the first node of the line
  local lines = {
    "local a = 1",
    "local b = 2",
    "local c = 3",
    "local function foo()",
    "return a",
    "end",
  }
  local scratch = scratchBuffer(lines)

  lazy_setup(function()
    vim.bo[scratch.bufnr].filetype = "lua"
  end)

  before_each(function()
    F.moveTo(1)
  end)

  describe("node", function()
    local cases = {
      {
        title = "wraps the node at the given line",
        input = 2,
        expected = { type = "variable_declaration", text = "local b = 2", range = { 1, 0, 1, 11 } },
      },
      {
        title = "wraps a node that spans several lines",
        input = 4,
        expected = {
          type = "function_declaration",
          text = "local function foo()\nreturn a\nend",
          range = { 3, 0, 5, 3 },
        },
      },
    }

    it_each(cases, function(case)
      local actual = F.node(case.input)

      assert.are.equal(case.expected.type, actual.type)
      assert.are.equal(case.expected.text, actual.text)
      assert.are.same(case.expected.range, actual.range)
      assert.is_not_nil(actual.__raw)
    end)

    it("defaults to the cursor line", function()
      F.moveTo(3)

      local actual = F.node()

      assert.are.equal("local c = 3", actual.text)
    end)

    describe("without a parser", function()
      local noParserBufnr

      before_each(function()
        noParserBufnr = vim.api.nvim_create_buf(false, true)
        vim.api.nvim_buf_set_lines(noParserBufnr, 0, -1, false, { "some text" })
        vim.api.nvim_set_current_buf(noParserBufnr)
        vim.bo[noParserBufnr].filetype = "oroshispecnoparser"
      end)

      after_each(function()
        vim.api.nvim_set_current_buf(scratch.bufnr)
        vim.api.nvim_buf_delete(noParserBufnr, { force = true })
      end)

      it("returns nil when the filetype has no parser", function()
        local actual = F.node(1)

        assert.is_nil(actual)
      end)
    end)
  end)

  -- assertNode: Compare a wrapped node to { type, text }, or to nil
  local function assertNode(expected, actual)
    if not expected then
      assert.is_nil(actual)
      return
    end

    assert.are.equal(expected.type, actual.type)
    assert.are.equal(expected.text, actual.text)
  end

  local foo = { type = "function_declaration", text = "local function foo()\nreturn a\nend" }

  describe("nodeParentOfType", function()
    local cases = {
      {
        title = "finds the closest parent of a requested type",
        input = { { "function_declaration" }, 5 },
        expected = foo,
      },
      { title = "accepts several types", input = { { "nope", "function_declaration" }, 5 }, expected = foo },
      {
        title = "returns nil when no parent has the requested type",
        input = { { "table_constructor" }, 5 },
        expected = nil,
      },
    }

    it_each(cases, function(case)
      local types, line = unpack(case.input)

      local actual = F.nodeParentOfType(types, F.node(line))

      assertNode(case.expected, actual)
    end)

    it("defaults to the node at the cursor", function()
      F.moveTo(5)

      local actual = F.nodeParentOfType({ "function_declaration" })

      assertNode(foo, actual)
    end)
  end)

  describe("nodeNextOfType", function()
    local cases = {
      {
        title = "finds a next sibling of a requested type, skipping others",
        input = { { "function_declaration" }, 1 },
        expected = foo,
      },
      {
        title = "finds the closest matching sibling first",
        input = { { "variable_declaration" }, 1 },
        expected = { type = "variable_declaration", text = "local b = 2" },
      },
      {
        title = "returns nil when no next sibling has the requested type",
        input = { { "variable_declaration" }, 4 },
        expected = nil,
      },
    }

    it_each(cases, function(case)
      local types, line = unpack(case.input)

      local actual = F.nodeNextOfType(types, F.node(line))

      assertNode(case.expected, actual)
    end)

    it("defaults to the node at the cursor", function()
      F.moveTo(2)

      local actual = F.nodeNextOfType({ "variable_declaration" })

      assert.are.equal("local c = 3", actual.text)
    end)
  end)

  describe("nodePreviousOfType", function()
    local cases = {
      {
        title = "finds the closest previous sibling of a requested type",
        input = { { "variable_declaration" }, 4 },
        expected = { type = "variable_declaration", text = "local c = 3" },
      },
      {
        title = "skips siblings of other types",
        input = { { "variable_declaration" }, 2 },
        expected = { type = "variable_declaration", text = "local a = 1" },
      },
      {
        title = "returns nil when no previous sibling has the requested type",
        input = { { "function_declaration" }, 3 },
        expected = nil,
      },
    }

    it_each(cases, function(case)
      local types, line = unpack(case.input)

      local actual = F.nodePreviousOfType(types, F.node(line))

      assertNode(case.expected, actual)
    end)

    it("defaults to the node at the cursor", function()
      F.moveTo(3)

      local actual = F.nodePreviousOfType({ "variable_declaration" })

      assert.are.equal("local b = 2", actual.text)
    end)
  end)

  describe("nodeChildOfType", function()
    local cases = {
      {
        title = "returns the first child when it has a requested type",
        input = { { "local" }, 1 },
        expected = { type = "local", text = "local" },
      },
      {
        title = "finds a later child of a requested type",
        input = { { "assignment_statement" }, 1 },
        expected = { type = "assignment_statement", text = "a = 1" },
      },
      {
        title = "returns nil when no child has the requested type",
        input = { { "table_constructor" }, 1 },
        expected = nil,
      },
    }

    it_each(cases, function(case)
      local types, line = unpack(case.input)

      local actual = F.nodeChildOfType(types, F.node(line))

      assertNode(case.expected, actual)
    end)

    it("defaults to the node at the cursor", function()
      F.moveTo(2)

      local actual = F.nodeChildOfType({ "assignment_statement" })

      assert.are.equal("b = 2", actual.text)
    end)
  end)

  describe("nodeOnLineOfType", function()
    local cases = {
      {
        title = "finds a node that starts on the line",
        input = { { "function_declaration" }, 4 },
        expected = "function_declaration",
      },
      { title = "finds a node nested in the line", input = { { "identifier" }, 1 }, expected = "identifier" },
      {
        title = "finds a node inside a multi-line node",
        input = { { "return_statement" }, 5 },
        expected = "return_statement",
      },
      {
        title = "does not find an ancestor that only spans the line",
        input = { { "function_declaration" }, 5 },
        expected = nil,
      },
      { title = "returns nil when no node matches", input = { { "table_constructor" }, 1 }, expected = nil },
      { title = "returns nil for a line before the first", input = { { "variable_declaration" }, 0 }, expected = nil },
    }

    it_each(cases, function(case)
      local actual = F.nodeOnLineOfType(unpack(case.input))

      assert.are.equal(case.expected, actual and actual.type)
    end)

    it("defaults to the cursor line", function()
      F.moveTo(2)

      local actual = F.nodeOnLineOfType({ "variable_declaration" })

      assert.are.equal("local b = 2", actual.text)
    end)
  end)
end)
