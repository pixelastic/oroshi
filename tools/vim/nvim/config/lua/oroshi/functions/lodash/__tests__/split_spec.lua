describe("oroshi/functions/lodash/split", function()
  local cases = {
    { title = "splits on a delimiter", input = "a,b,c", delimiter = ",", expected = { "a", "b", "c" } },
    { title = "returns the whole string without delimiter", input = "abc", delimiter = ",", expected = { "abc" } },
    { title = "splits on plain text, not patterns", input = "a.b.c", delimiter = ".", expected = { "a", "b", "c" } },
    {
      title = "splits on a multi-character delimiter",
      input = "a--b--c",
      delimiter = "--",
      expected = { "a", "b", "c" },
    },
    { title = "keeps empty fields", input = "a,,b", delimiter = ",", expected = { "a", "", "b" } },
  }

  it_each(cases, function(case)
    local actual = F.split(case.input, case.delimiter)

    assert.are.same(case.expected, actual)
  end)
end)
