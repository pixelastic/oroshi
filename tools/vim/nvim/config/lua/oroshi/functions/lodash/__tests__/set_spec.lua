describe("oroshi/functions/lodash/set", function()
  local cases = {
    { title = "sets a top-level key", input = {}, path = "a", value = 1, expected = { a = 1 } },
    { title = "overwrites an existing value", input = { a = 1 }, path = "a", value = 2, expected = { a = 2 } },
    {
      title = "creates intermediate tables",
      input = {},
      path = "a.b.c",
      value = 3,
      expected = { a = { b = { c = 3 } } },
    },
    {
      title = "keeps sibling keys",
      input = { a = { x = 1 } },
      path = "a.y",
      value = 2,
      expected = { a = { x = 1, y = 2 } },
    },
    {
      title = "overwrites a nested value",
      input = { a = { b = 1 } },
      path = "a.b",
      value = 2,
      expected = { a = { b = 2 } },
    },
    { title = "sets a table value", input = {}, path = "a", value = { 1, 2 }, expected = { a = { 1, 2 } } },
  }

  it_each(cases, function(case)
    local container = F.clone(case.input)

    F.set(container, case.path, case.value)

    assert.are.same(case.expected, container)
  end)

  it("mutates the collection in place", function()
    local container = {}

    local actual = F.set(container, "a", 1)

    assert.is_nil(actual)
    assert.are.same({ a = 1 }, container)
  end)
end)
