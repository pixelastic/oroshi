describe("oroshi/plugins/helpers/statusline", function()
  local statusline = O_require("oroshi/plugins/helpers/statusline")

  describe("getHighestSeverity", function()
    local severity = vim.diagnostic.severity
    local cases = {
      { title = "returns success for an empty list", input = {}, expected = "success" },
      {
        title = "returns the severity of a single diagnostic",
        input = { { severity = severity.WARN } },
        expected = "warning",
      },
      {
        title = "picks the most severe of several",
        input = { { severity = severity.HINT }, { severity = severity.ERROR }, { severity = severity.WARN } },
        expected = "error",
      },
      {
        title = "ignores the order of the list",
        input = { { severity = severity.ERROR }, { severity = severity.INFO } },
        expected = "error",
      },
      {
        title = "picks info over hint",
        input = { { severity = severity.HINT }, { severity = severity.INFO } },
        expected = "info",
      },
      {
        title = "returns hint when it is the only severity",
        input = { { severity = severity.HINT }, { severity = severity.HINT } },
        expected = "hint",
      },
    }

    it_each(cases, function(case)
      local actual = statusline.getHighestSeverity(case.input)

      assert.are.equal(case.expected, actual)
    end)
  end)

  describe("severityIntToString", function()
    local cases = {
      { title = "maps 1 to error", input = 1, expected = "error" },
      { title = "maps 2 to warning", input = 2, expected = "warning" },
      { title = "maps 3 to info", input = 3, expected = "info" },
      { title = "maps 4 to hint", input = 4, expected = "hint" },
      { title = "maps 5 to success", input = 5, expected = "success" },
      { title = "returns nil for an unknown value", input = 6, expected = nil },
      { title = "returns nil for zero", input = 0, expected = nil },
      { title = "returns nil for nil", input = nil, expected = nil },
    }

    it_each(cases, function(case)
      local actual = statusline.severityIntToString(case.input)

      assert.are.equal(case.expected, actual)
    end)
  end)
end)
