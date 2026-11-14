describe("oroshi/functions/lodash/pick", function()
  local cases = {
    {
      title = "keeps only the requested keys",
      input = { a = 1, b = 2, c = 3 },
      keys = { "a", "c" },
      expected = { a = 1, c = 3 },
    },
    { title = "ignores missing keys", input = { a = 1 }, keys = { "a", "z" }, expected = { a = 1 } },
    { title = "keeps false values", input = { a = false, b = 2 }, keys = { "a" }, expected = { a = false } },
    { title = "keeps table values", input = { a = { b = 1 } }, keys = { "a" }, expected = { a = { b = 1 } } },
    { title = "returns an empty table for no keys", input = { a = 1 }, keys = {}, expected = {} },
    { title = "returns an empty table for an empty collection", input = {}, keys = { "a" }, expected = {} },
  }

  it_each(cases, function(case)
    local actual = F.pick(case.input, case.keys)

    assert.are.same(case.expected, actual)
  end)

  it("does not mutate the collection", function()
    local input = { a = 1, b = 2 }

    F.pick(input, { "a" })

    assert.are.same({ a = 1, b = 2 }, input)
  end)
end)
