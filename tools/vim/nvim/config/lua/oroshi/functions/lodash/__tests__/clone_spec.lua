describe("oroshi/functions/lodash/clone", function()
  local cases = {
    { title = "copies a flat table", input = { a = 1, b = 2 } },
    { title = "copies a list", input = { 1, 2, 3 } },
    { title = "copies nested tables", input = { a = { b = { c = 1 } } } },
    { title = "copies an empty table", input = {} },
  }

  it_each(cases, function(case)
    local actual = F.clone(case.input)

    assert.are.same(case.input, actual)
    assert.are_not.equal(case.input, actual)
  end)

  it("copies nested tables deeply", function()
    local input = { a = { b = 1 } }

    local actual = F.clone(input)
    actual.a.b = 2

    assert.are.equal(1, input.a.b)
    assert.are_not.equal(input.a, actual.a)
  end)

  it("returns primitives unchanged", function()
    local actualNumber = F.clone(42)
    local actualString = F.clone("text")

    assert.are.equal(42, actualNumber)
    assert.are.equal("text", actualString)
  end)
end)
