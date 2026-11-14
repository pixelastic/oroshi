describe("oroshi/functions/lodash/includes", function()
  describe("strings", function()
    local cases = {
      { title = "finds a substring", input = "hello", value = "ell", expected = true },
      { title = "rejects a missing substring", input = "hello", value = "xyz", expected = false },
      { title = "finds plain text, not patterns", input = "a.c", value = ".", expected = true },
      { title = "does not treat the value as a pattern", input = "abc", value = "a.c", expected = false },
    }

    it_each(cases, function(case)
      local actual = F.includes(case.input, case.value)

      assert.are.equal(case.expected, actual)
    end)
  end)

  describe("collections", function()
    local cases = {
      { title = "finds a value in an array", input = { 1, 2, 3 }, value = 2, expected = true },
      { title = "rejects a missing value", input = { 1, 2, 3 }, value = 4, expected = false },
      { title = "finds a string element", input = { "a", "b" }, value = "b", expected = true },
      { title = "does not match a substring of an element", input = { "hello" }, value = "ell", expected = false },
      { title = "does not coerce types", input = { 1, 2 }, value = "1", expected = false },
      { title = "finds a value in a dictionary", input = { a = 1, b = 2 }, value = 2, expected = true },
      { title = "does not look at dictionary keys", input = { a = 1 }, value = "a", expected = false },
      { title = "rejects any value in an empty table", input = {}, value = 1, expected = false },
    }

    it_each(cases, function(case)
      local actual = F.includes(case.input, case.value)

      assert.are.equal(case.expected, actual)
    end)
  end)
end)
