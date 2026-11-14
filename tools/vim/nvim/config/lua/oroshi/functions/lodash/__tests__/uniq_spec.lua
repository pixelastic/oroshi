describe("oroshi/functions/lodash/uniq", function()
  local input

  -- Shared read-only context, built once for the whole spec
  lazy_setup(function()
    input = { 3, 1, 3, 2, 1 }
  end)

  it("removes duplicates", function()
    local actual = F.uniq(input)

    assert.are.same({ 3, 1, 2 }, actual)
  end)

  it("keeps the first occurrence order", function()
    local actual = F.uniq({ "b", "a", "b", "c", "a" })

    assert.are.same({ "b", "a", "c" }, actual)
  end)

  it("keeps a table without duplicates as is", function()
    local actual = F.uniq({ 1, 2, 3 })

    assert.are.same({ 1, 2, 3 }, actual)
  end)

  it("returns an empty table for an empty table", function()
    local actual = F.uniq({})

    assert.are.same({}, actual)
  end)

  it("compares tables by identity", function()
    local item = { 1 }

    local actual = F.uniq({ item, item, { 1 } })

    assert.are.equal(2, #actual)
  end)

  it("returns a new table and leaves the input untouched", function()
    local actual = F.uniq(input)

    assert.are_not.equal(input, actual)
    assert.are.same({ 3, 1, 3, 2, 1 }, input)
  end)
end)
