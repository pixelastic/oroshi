describe("oroshi/functions/lodash/includes", function()
  local cases = {
    { title = "finds a substring", input = "hello", value = "ell", expected = true },
    { title = "rejects a missing substring", input = "hello", value = "xyz", expected = false },
    { title = "finds plain text, not patterns", input = "a.c", value = ".", expected = true },
    { title = "does not treat the value as a pattern", input = "abc", value = "a.c", expected = false },
  }

  it_each(cases, function(case)
    local actual = F.includes(case.input, case.value)

    assert.are.equal(case.expected, actual)
  end)
end)
