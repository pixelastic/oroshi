describe("oroshi/functions/lodash/substring", function()
  local cases = {
    { title = "uses 0-based indices", input = "hello", from = 1, to = 3, expected = "el" },
    { title = "reads to the end when the end is missing", input = "hello", from = 2, expected = "llo" },
    { title = "reads from the start when the start is nil", input = "hello", to = 2, expected = "he" },
    { title = "returns the whole string without indices", input = "hello", expected = "hello" },
    { title = "counts a negative start from the end", input = "hello", from = -3, expected = "llo" },
    { title = "counts a negative end from the end", input = "hello", from = 0, to = -1, expected = "hell" },
    { title = "swaps a reversed range", input = "hello", from = 3, to = 1, expected = "el" },
  }

  it_each(cases, function(case)
    local actual = F.substring(case.input, case.from, case.to)

    assert.are.equal(case.expected, actual)
  end)
end)
