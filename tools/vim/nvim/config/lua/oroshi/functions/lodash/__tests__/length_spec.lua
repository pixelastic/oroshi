describe("oroshi/functions/lodash/length", function()
  local cases = {
    { title = "counts the characters of a string", input = "hello", expected = 5 },
    { title = "counts the bytes of a multibyte string", input = "é", expected = 2 },
    { title = "returns 0 for an empty string", input = "", expected = 0 },
    { title = "counts the elements of an array", input = { "a", "b", "c" }, expected = 3 },
    { title = "counts the keys of a dictionary", input = { a = 1, b = 2 }, expected = 2 },
    { title = "returns 0 for an empty table", input = {}, expected = 0 },
    { title = "returns 0 for a number", input = 42, expected = 0 },
    { title = "returns 0 for nil", input = nil, expected = 0 },
  }

  it_each(cases, function(case)
    local actual = F.length(case.input)

    assert.are.equal(case.expected, actual)
  end)
end)
