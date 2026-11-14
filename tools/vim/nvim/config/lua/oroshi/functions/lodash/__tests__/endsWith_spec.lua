describe("oroshi/functions/lodash/endsWith", function()
  local cases = {
    { title = "matches a suffix", input = "hello", suffix = "lo", expected = true },
    { title = "rejects a non-suffix", input = "hello", suffix = "he", expected = false },
    { title = "matches the whole string", input = "hello", suffix = "hello", expected = true },
    { title = "rejects a suffix longer than the input", input = "lo", suffix = "hello", expected = false },
    { title = "matches plain text, not patterns", input = "abc.", suffix = ".", expected = true },
    { title = "does not treat the suffix as a pattern", input = "abc", suffix = ".", expected = false },
  }

  it_each(cases, function(case)
    local actual = F.endsWith(case.input, case.suffix)

    assert.are.equal(case.expected, actual)
  end)
end)
