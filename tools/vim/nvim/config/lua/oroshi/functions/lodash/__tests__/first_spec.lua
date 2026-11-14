describe("oroshi/functions/lodash/first", function()
  local cases = {
    { title = "returns the first element", input = { 1, 2, 3 }, expected = 1 },
    { title = "returns the only element", input = { "a" }, expected = "a" },
    { title = "returns nil for an empty table", input = {}, expected = nil },
  }

  it_each(cases, function(case)
    local actual = F.first(case.input)

    assert.are.equal(case.expected, actual)
  end)
end)
