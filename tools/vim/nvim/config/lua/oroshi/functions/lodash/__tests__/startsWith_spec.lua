describe("oroshi/functions/lodash/startsWith", function()
  local cases = {
    { title = "matches a prefix", input = "hello", prefix = "he", expected = true },
    { title = "rejects a non-prefix", input = "hello", prefix = "lo", expected = false },
    { title = "matches the whole string", input = "hello", prefix = "hello", expected = true },
    { title = "rejects a prefix longer than the input", input = "he", prefix = "hello", expected = false },
    { title = "matches plain text, not patterns", input = "a.c", prefix = "a.", expected = true },
    { title = "does not treat the prefix as a pattern", input = "abc", prefix = "a.", expected = false },
  }

  it_each(cases, function(case)
    local actual = F.startsWith(case.input, case.prefix)

    assert.are.equal(case.expected, actual)
  end)
end)
