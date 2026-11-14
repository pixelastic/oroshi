describe("oroshi/functions/lodash/isString", function()
  local cases = {
    { title = "accepts a string", input = "hello", expected = true },
    { title = "accepts an empty string", input = "", expected = true },
    { title = "rejects nil", input = nil, expected = false },
    { title = "rejects a number", input = 1, expected = false },
    { title = "rejects a boolean", input = true, expected = false },
    { title = "rejects a table", input = {}, expected = false },
    { title = "rejects a function", input = function() end, expected = false },
  }

  it_each(cases, function(case)
    local actual = F.isString(case.input)

    assert.are.equal(case.expected, actual)
  end)
end)
