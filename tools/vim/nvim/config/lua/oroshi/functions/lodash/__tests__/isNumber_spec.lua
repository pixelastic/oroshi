describe("oroshi/functions/lodash/isNumber", function()
  local cases = {
    { title = "accepts an integer", input = 42, expected = true },
    { title = "accepts a float", input = 1.5, expected = true },
    { title = "accepts zero", input = 0, expected = true },
    { title = "accepts a negative number", input = -3, expected = true },
    { title = "rejects nil", input = nil, expected = false },
    { title = "rejects a numeric string", input = "42", expected = false },
    { title = "rejects a boolean", input = true, expected = false },
    { title = "rejects a table", input = {}, expected = false },
    { title = "rejects a function", input = function() end, expected = false },
  }

  it_each(cases, function(case)
    local actual = F.isNumber(case.input)

    assert.are.equal(case.expected, actual)
  end)
end)
