describe("oroshi/functions/lodash/castCollection", function()
  local callback = function() end

  local cases = {
    { title = "wraps a string", input = "a", expected = { "a" } },
    { title = "wraps a number", input = 1, expected = { 1 } },
    { title = "wraps a boolean", input = false, expected = { false } },
    { title = "wraps a function", input = callback, expected = { callback } },
    { title = "wraps nil into an empty table", input = nil, expected = {} },
    { title = "keeps an array", input = { 1, 2 }, expected = { 1, 2 } },
    { title = "keeps a dictionary", input = { a = 1 }, expected = { a = 1 } },
    { title = "keeps an empty table", input = {}, expected = {} },
  }

  it_each(cases, function(case)
    local actual = F.castCollection(case.input)

    assert.are.same(case.expected, actual)
  end)

  it("returns the same table, not a copy", function()
    local input = { 1 }

    local actual = F.castCollection(input)

    assert.are.equal(input, actual)
  end)
end)
