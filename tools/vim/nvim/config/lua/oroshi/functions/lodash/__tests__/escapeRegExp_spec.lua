describe("oroshi/functions/lodash/escapeRegExp", function()
  local cases = {
    { title = "escapes a dot", input = "a.b", expected = "a%.b" },
    { title = "escapes a percent sign", input = "100%", expected = "100%%" },
    { title = "escapes every special character", input = "^$()%.[]*+-?", expected = "%^%$%(%)%%%.%[%]%*%+%-%?" },
    { title = "keeps plain text untouched", input = "hello", expected = "hello" },
  }

  it_each(cases, function(case)
    local actual = F.escapeRegExp(case.input)

    assert.are.equal(case.expected, actual)
  end)

  it("builds a pattern that matches the input literally", function()
    local pattern = F.escapeRegExp("a.b*c")

    local actual = string.find("xx a.b*c yy", pattern)

    assert.are.equal(4, actual)
  end)
end)
