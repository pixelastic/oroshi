describe("oroshi/functions/lodash/replace", function()
  local cases = {
    { title = "replaces all occurrences", input = "aaa", from = "a", to = "b", expected = "bbb" },
    { title = "stops after n replacements", input = "aaa", from = "a", to = "b", n = 2, expected = "bba" },
    {
      title = "supports captures",
      input = "hello world",
      from = "(%w+) (%w+)",
      to = "%2 %1",
      expected = "world hello",
    },
    { title = "returns the input when nothing matches", input = "hello", from = "x", to = "y", expected = "hello" },
  }

  it_each(cases, function(case)
    local actual = F.replace(case.input, case.from, case.to, case.n)

    assert.are.equal(case.expected, actual)
  end)
end)
