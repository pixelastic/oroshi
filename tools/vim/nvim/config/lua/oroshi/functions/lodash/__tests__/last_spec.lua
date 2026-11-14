describe("oroshi/functions/lodash/last", function()
  local cases = {
    { title = "returns the last element", input = { 1, 2, 3 }, expected = 3 },
    { title = "returns the only element", input = { "a" }, expected = "a" },
    { title = "returns nil for an empty table", input = {}, expected = nil },
  }

  it_each(cases, function(case)
    local actual = F.last(case.input)

    assert.are.equal(case.expected, actual)
  end)
end)
