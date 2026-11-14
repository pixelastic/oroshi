describe("oroshi/functions/lodash/trim", function()
  local cases = {
    { title = "removes surrounding whitespace by default", input = "  hello  ", expected = "hello" },
    { title = "removes tabs and newlines by default", input = "\t\nhello\n\t", expected = "hello" },
    { title = "keeps inner whitespace", input = "  hello world  ", expected = "hello world" },
    { title = "returns an empty string for whitespace only", input = "   ", expected = "" },
    { title = "removes custom characters when given", input = "xxhelloxx", characters = "x", expected = "hello" },
    {
      title = "keeps whitespace with custom characters",
      input = "x hello x",
      characters = "x",
      expected = " hello ",
    },
  }

  it_each(cases, function(case)
    local actual = F.trim(case.input, case.characters)

    assert.are.equal(case.expected, actual)
  end)
end)
