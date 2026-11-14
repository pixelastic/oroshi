describe("oroshi/functions/lodash/get", function()
  local cases = {
    { title = "reads a top-level key", input = { a = 1 }, path = "a", expected = 1 },
    { title = "reads a nested path", input = { a = { b = { c = 3 } } }, path = "a.b.c", expected = 3 },
    { title = "reads a table value", input = { a = { b = 2 } }, path = "a", expected = { b = 2 } },
    { title = "reads a false value", input = { a = false }, path = "a", expected = false },
    { title = "returns the default for a missing key", input = { a = 1 }, path = "b", default = "x", expected = "x" },
    {
      title = "returns the default for a missing nested path",
      input = { a = {} },
      path = "a.b.c",
      default = 0,
      expected = 0,
    },
    { title = "returns nil without a default", input = { a = 1 }, path = "b", expected = nil },
    { title = "returns the default for a nil collection", input = nil, path = "a", default = "x", expected = "x" },
  }

  it_each(cases, function(case)
    local actual = F.get(case.input, case.path, case.default)

    assert.are.same(case.expected, actual)
  end)
end)
