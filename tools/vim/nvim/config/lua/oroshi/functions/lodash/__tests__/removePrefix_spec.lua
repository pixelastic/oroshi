describe("oroshi/functions/lodash/removePrefix", function()
  local cases = {
    {
      title = "removes the prefix when the input starts with it",
      input = "/a/b/c.lua",
      prefix = "/a/b",
      expected = "/c.lua",
    },
    {
      title = "returns the input unchanged when the prefix does not match",
      input = "/a/b/c.lua",
      prefix = "/x",
      expected = "/a/b/c.lua",
    },
    {
      title = "returns the input unchanged when the prefix is empty",
      input = "/a/b/c.lua",
      prefix = "",
      expected = "/a/b/c.lua",
    },
    {
      title = "returns an empty string when the prefix equals the input",
      input = "/a/b",
      prefix = "/a/b",
      expected = "",
    },
    { title = "treats a dot in the prefix as a plain character", input = "axb", prefix = "a.", expected = "axb" },
    { title = "removes a prefix containing a dot", input = "a.b/c", prefix = "a.b", expected = "/c" },
    {
      title = "treats a percent sign in the prefix as a plain character",
      input = "100%/x",
      prefix = "100%",
      expected = "/x",
    },
  }

  it_each(cases, function(case)
    local actual = F.removePrefix(case.input, case.prefix)

    assert.are.equal(case.expected, actual)
  end)
end)
