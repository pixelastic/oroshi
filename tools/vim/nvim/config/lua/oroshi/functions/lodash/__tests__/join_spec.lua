describe("oroshi/functions/lodash/join", function()
  local cases = {
    { title = "joins with a comma and a space by default", input = { "a", "b", "c" }, expected = "a, b, c" },
    { title = "joins with a custom delimiter", input = { "a", "b", "c" }, delimiter = "-", expected = "a-b-c" },
    { title = "joins with an empty delimiter", input = { "a", "b" }, delimiter = "", expected = "ab" },
    { title = "joins numbers", input = { 1, 2 }, delimiter = "+", expected = "1+2" },
    { title = "returns the element alone for a single element", input = { "a" }, expected = "a" },
    { title = "returns an empty string for an empty table", input = {}, expected = "" },
  }

  it_each(cases, function(case)
    local actual = F.join(case.input, case.delimiter)

    assert.are.equal(case.expected, actual)
  end)
end)
