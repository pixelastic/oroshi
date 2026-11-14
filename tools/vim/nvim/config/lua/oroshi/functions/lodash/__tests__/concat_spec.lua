describe("oroshi/functions/lodash/concat", function()
  local cases = {
    { title = "joins two tables", input = { { 1, 2 }, { 3 } }, expected = { 1, 2, 3 } },
    { title = "joins many tables", input = { { 1 }, { 2 }, { 3 }, { 4 } }, expected = { 1, 2, 3, 4 } },
    { title = "skips empty tables", input = { {}, { 1 }, {} }, expected = { 1 } },
    { title = "returns an empty table without arguments", input = {}, expected = {} },
    { title = "does not flatten nested tables", input = { { { 1 } }, { 2 } }, expected = { { 1 }, 2 } },
  }

  it_each(cases, function(case)
    local actual = F.concat(unpack(case.input))

    assert.are.same(case.expected, actual)
  end)

  it("returns a new table and leaves the inputs untouched", function()
    local first = { 1, 2 }
    local second = { 3 }

    local actual = F.concat(first, second)

    assert.are_not.equal(first, actual)
    assert.are.same({ 1, 2 }, first)
    assert.are.same({ 3 }, second)
  end)
end)
