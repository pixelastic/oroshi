describe("oroshi/functions/lodash", function()
  local helpers
  local cases = {
    { title = "loads a string helper", name = "startsWith", expected = "function" },
    { title = "loads an array helper", name = "compact", expected = "function" },
    { title = "loads an object helper", name = "clone", expected = "function" },
    { title = "loads a type helper", name = "isString", expected = "function" },
  }

  lazy_setup(function()
    helpers = O_require("oroshi/functions/lodash")
  end)

  it_each(cases, function(case)
    local actual = type(helpers[case.name])

    assert.are.equal(case.expected, actual)
  end)

  it("does not load init or the specs as helpers", function()
    assert.is_nil(helpers.init)
    assert.is_nil(helpers.startsWith_spec)
  end)
end)
