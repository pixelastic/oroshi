describe("oroshi/functions/lodash/isCollection", function()
  local cases = {
    { title = "accepts an array", input = { 1, 2 }, expected = true },
    { title = "accepts a dictionary", input = { a = 1 }, expected = true },
    { title = "accepts an empty table", input = {}, expected = true },
    { title = "rejects nil", input = nil, expected = false },
    { title = "rejects a string", input = "hello", expected = false },
    { title = "rejects a number", input = 1, expected = false },
    { title = "rejects a boolean", input = true, expected = false },
    { title = "rejects a function", input = function() end, expected = false },
  }

  it_each(cases, function(case)
    local actual = F.isCollection(case.input)

    assert.are.equal(case.expected, actual)
  end)
end)
