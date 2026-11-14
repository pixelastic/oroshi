describe("oroshi/functions/lodash/flatten", function()
  local input

  -- Shared read-only context, built once for the whole spec
  lazy_setup(function()
    input = { 1, { 2, 3 }, { 4, { 5 } }, {} }
  end)

  it("flattens one level", function()
    local actual = F.flatten(input)

    assert.are.same({ 1, 2, 3, 4, { 5 } }, actual)
  end)

  it("keeps non-table values in place", function()
    local actual = F.flatten({ "a", { "b" }, "c" })

    assert.are.same({ "a", "b", "c" }, actual)
  end)

  it("returns an empty table for an empty table", function()
    local actual = F.flatten({})

    assert.are.same({}, actual)
  end)

  it("returns a new table and leaves the input untouched", function()
    local actual = F.flatten(input)

    assert.are_not.equal(input, actual)
    assert.are.same({ 1, { 2, 3 }, { 4, { 5 } }, {} }, input)
  end)
end)
