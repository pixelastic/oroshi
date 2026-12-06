describe("oroshi/plugins/helpers/code-quality", function()
  local codeQuality = O_require("oroshi/plugins/helpers/code-quality")
  local severity = vim.diagnostic.severity

  describe("lintParser", function()
    local emptyCases = {
      { title = "returns an empty list for nil", input = nil },
      { title = "returns an empty list for an empty string", input = "" },
      { title = "returns an empty list for an empty JSON array", input = "[]" },
    }

    it_each(emptyCases, function(case)
      local actual = codeQuality.lintParser(case.input)

      assert.are.same({}, actual)
    end)

    describe("severity", function()
      local cases = {
        { title = "maps error", input = "error", expected = severity.ERROR },
        { title = "maps warning", input = "warning", expected = severity.WARN },
        { title = "maps warn", input = "warn", expected = severity.WARN },
        { title = "maps info", input = "info", expected = severity.INFO },
        { title = "maps style to hint", input = "style", expected = severity.HINT },
        { title = "maps hint", input = "hint", expected = severity.HINT },
        { title = "leaves an unknown level unset", input = "unknown", expected = nil },
      }

      it_each(cases, function(case)
        local output = vim.json.encode({
          { level = case.input, line = 1, endLine = 1, column = 1, endColumn = 2 },
        })

        local actual = codeQuality.lintParser(output)

        assert.are.equal(case.expected, actual[1].severity)
      end)
    end)

    it("converts one-based positions to zero-based", function()
      local output = vim.json.encode({
        { level = "error", line = 3, endLine = 4, column = 5, endColumn = 9 },
      })

      local actual = codeQuality.lintParser(output)

      assert.are.equal(2, actual[1].lnum)
      assert.are.equal(3, actual[1].end_lnum)
      assert.are.equal(4, actual[1].col)
      assert.are.equal(8, actual[1].end_col)
    end)

    it("copies the message and code and exposes the code to LSP", function()
      local output = vim.json.encode({
        { level = "error", code = "E001", message = "boom", line = 1, endLine = 1, column = 1, endColumn = 2 },
      })

      local actual = codeQuality.lintParser(output)

      assert.are.equal("boom", actual[1].message)
      assert.are.equal("E001", actual[1].code)
      assert.are.same({ lsp = { code = "E001" } }, actual[1].user_data)
    end)

    it("uses the source when present", function()
      local output = vim.json.encode({
        { level = "error", source = "eslint", code = "E001", line = 1, endLine = 1, column = 1, endColumn = 2 },
      })

      local actual = codeQuality.lintParser(output)

      assert.are.equal("eslint", actual[1].source)
    end)

    it("falls back to the code when the source is missing", function()
      local output = vim.json.encode({
        { level = "error", code = "E001", line = 1, endLine = 1, column = 1, endColumn = 2 },
      })

      local actual = codeQuality.lintParser(output)

      assert.are.equal("E001", actual[1].source)
    end)

    it("keeps one diagnostic per item, in order", function()
      local output = vim.json.encode({
        { level = "error", message = "first", line = 1, endLine = 1, column = 1, endColumn = 2 },
        { level = "warn", message = "second", line = 2, endLine = 2, column = 1, endColumn = 2 },
      })

      local actual = codeQuality.lintParser(output)

      assert.are.equal(2, #actual)
      assert.are.equal("first", actual[1].message)
      assert.are.equal("second", actual[2].message)
    end)

    describe("one diagnostic per line", function()
      it("keeps only one diagnostic per line", function()
        local output = vim.json.encode({
          { level = "error", message = "first", line = 1, endLine = 1, column = 1, endColumn = 2 },
          { level = "error", message = "second", line = 1, endLine = 1, column = 5, endColumn = 6 },
          { level = "info", message = "third", line = 1, endLine = 1, column = 8, endColumn = 9 },
        })

        local actual = codeQuality.lintParser(output)

        assert.are.equal(1, #actual)
      end)

      it("keeps the error when a warning and an error share a line", function()
        local output = vim.json.encode({
          { level = "warning", message = "warning", line = 1, endLine = 1, column = 1, endColumn = 2 },
          { level = "error", message = "error", line = 1, endLine = 1, column = 5, endColumn = 6 },
        })

        local actual = codeQuality.lintParser(output)

        assert.are.equal(1, #actual)
        assert.are.equal("error", actual[1].message)
      end)

      it("keeps the most severe level in the order error, warn, info, hint", function()
        local output = vim.json.encode({
          { level = "hint", message = "hint", line = 1, endLine = 1, column = 1, endColumn = 2 },
          { level = "info", message = "info", line = 1, endLine = 1, column = 1, endColumn = 2 },
          { level = "warn", message = "warn", line = 1, endLine = 1, column = 1, endColumn = 2 },
        })

        local actual = codeQuality.lintParser(output)

        assert.are.equal(1, #actual)
        assert.are.equal("warn", actual[1].message)
      end)

      it("keeps the first diagnostic when two share a line and a severity", function()
        local output = vim.json.encode({
          { level = "warning", message = "first", line = 1, endLine = 1, column = 1, endColumn = 2 },
          { level = "warning", message = "second", line = 1, endLine = 1, column = 5, endColumn = 6 },
        })

        local actual = codeQuality.lintParser(output)

        assert.are.equal(1, #actual)
        assert.are.equal("first", actual[1].message)
      end)

      it("keeps diagnostics of different lines, in their original order", function()
        local output = vim.json.encode({
          { level = "warning", message = "line 3", line = 3, endLine = 3, column = 1, endColumn = 2 },
          { level = "error", message = "line 1", line = 1, endLine = 1, column = 1, endColumn = 2 },
          { level = "warning", message = "line 1 warning", line = 1, endLine = 1, column = 5, endColumn = 6 },
          { level = "error", message = "line 2", line = 2, endLine = 2, column = 1, endColumn = 2 },
        })

        local actual = codeQuality.lintParser(output)

        assert.are.equal(3, #actual)
        assert.are.equal("line 3", actual[1].message)
        assert.are.equal("line 1", actual[2].message)
        assert.are.equal("line 2", actual[3].message)
      end)

      it("keeps end_lnum and end_col on the kept diagnostic", function()
        local output = vim.json.encode({
          { level = "warning", message = "warning", line = 2, endLine = 2, column = 1, endColumn = 3 },
          { level = "error", message = "error", line = 2, endLine = 4, column = 5, endColumn = 9 },
        })

        local actual = codeQuality.lintParser(output)

        assert.are.equal(1, #actual)
        assert.are.equal(3, actual[1].end_lnum)
        assert.are.equal(8, actual[1].end_col)
      end)
    end)
  end)
end)
