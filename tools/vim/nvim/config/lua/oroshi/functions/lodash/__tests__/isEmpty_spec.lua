describe("oroshi/functions/lodash/isEmpty", function()
  local cases = {
    { title = "accepts an empty table", input = {}, expected = true },
    { title = "accepts an empty string", input = "", expected = true },
    { title = "rejects a non-empty array", input = { 1 }, expected = false },
    { title = "rejects a non-empty string", input = "a", expected = false },
    { title = "rejects an array holding false", input = { false }, expected = false },
    { title = "treats a dictionary as empty because it has no array part", input = { a = 1 }, expected = true },
  }

  it_each(cases, function(case)
    local actual = F.isEmpty(case.input)

    assert.are.equal(case.expected, actual)
  end)
end)
