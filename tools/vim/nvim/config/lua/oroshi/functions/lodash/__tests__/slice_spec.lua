describe("oroshi/functions/lodash/slice", function()
  local input

  -- Shared read-only context, built once for the whole spec
  lazy_setup(function()
    input = { "a", "b", "c", "d", "e" }
  end)

  local cases = {
    { title = "returns a copy without bounds", start = nil, finish = nil, expected = { "a", "b", "c", "d", "e" } },
    { title = "starts at a 0-based index", start = 2, finish = nil, expected = { "c", "d", "e" } },
    { title = "excludes the end index", start = 1, finish = 3, expected = { "b", "c" } },
    { title = "starts at 0 by default", start = nil, finish = 2, expected = { "a", "b" } },
    { title = "counts a negative start from the end", start = -2, finish = nil, expected = { "d", "e" } },
    { title = "counts a negative end from the end", start = 0, finish = -1, expected = { "a", "b", "c", "d" } },
    { title = "accepts two negative indices", start = -3, finish = -1, expected = { "c", "d" } },
    { title = "clamps an end past the length", start = 3, finish = 99, expected = { "d", "e" } },
    { title = "clamps a negative start past the beginning", start = -99, finish = 2, expected = { "a", "b" } },
    { title = "returns an empty table when start is past the length", start = 9, finish = nil, expected = {} },
    { title = "returns an empty table when start equals end", start = 2, finish = 2, expected = {} },
    { title = "returns an empty table when start is after end", start = 3, finish = 1, expected = {} },
  }

  it_each(cases, function(case)
    local actual = F.slice(input, case.start, case.finish)

    assert.are.same(case.expected, actual)
  end)

  it("returns an empty table for an empty table", function()
    local actual = F.slice({}, 0, 2)

    assert.are.same({}, actual)
  end)

  it("returns a new table and leaves the input untouched", function()
    local actual = F.slice(input)

    assert.are_not.equal(input, actual)
    assert.are.same({ "a", "b", "c", "d", "e" }, input)
  end)
end)
