describe("oroshi/functions/lodash/merge", function()
  local cases = {
    { title = "combines disjoint keys", one = { a = 1 }, two = { b = 2 }, expected = { a = 1, b = 2 } },
    { title = "lets the second table win", one = { a = 1 }, two = { a = 2 }, expected = { a = 2 } },
    {
      title = "merges nested tables",
      one = { a = { x = 1, y = 2 } },
      two = { a = { y = 3, z = 4 } },
      expected = { a = { x = 1, y = 3, z = 4 } },
    },
    { title = "lets a false value win", one = { a = true }, two = { a = false }, expected = { a = false } },
    { title = "treats a nil first table as empty", one = nil, two = { a = 1 }, expected = { a = 1 } },
    { title = "treats a nil second table as empty", one = { a = 1 }, two = nil, expected = { a = 1 } },
    { title = "returns an empty table for two nils", one = nil, two = nil, expected = {} },
  }

  it_each(cases, function(case)
    local actual = F.merge(case.one, case.two)

    assert.are.same(case.expected, actual)
  end)

  it("does not mutate the inputs", function()
    local one = { a = { x = 1 } }
    local two = { a = { y = 2 } }

    F.merge(one, two)

    assert.are.same({ a = { x = 1 } }, one)
    assert.are.same({ a = { y = 2 } }, two)
  end)
end)
