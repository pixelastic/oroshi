describe("oroshi/functions/lodash/isFunction", function()
  local cases = {
    { title = "accepts a function", input = function() end, expected = true },
    { title = "accepts a built-in function", input = print, expected = true },
    { title = "rejects nil", input = nil, expected = false },
    { title = "rejects a string", input = "print", expected = false },
    { title = "rejects a number", input = 1, expected = false },
    { title = "rejects a boolean", input = true, expected = false },
    { title = "rejects a table", input = {}, expected = false },
  }

  it_each(cases, function(case)
    local actual = F.isFunction(case.input)

    assert.are.equal(case.expected, actual)
  end)
end)
