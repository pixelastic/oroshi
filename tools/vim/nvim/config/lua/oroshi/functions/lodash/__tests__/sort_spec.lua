describe("oroshi/functions/lodash/sort", function()
  local numbers

  -- Shared read-only context, built once for the whole spec
  lazy_setup(function()
    numbers = { 3, 10, 1, 2 }
  end)

  it("sorts numbers in ascending order", function()
    local actual = F.sort(numbers)

    assert.are.same({ 1, 2, 3, 10 }, actual)
  end)

  it("sorts strings in ascending order", function()
    local actual = F.sort({ "b", "c", "a" })

    assert.are.same({ "a", "b", "c" }, actual)
  end)

  it("returns an empty table for an empty table", function()
    local actual = F.sort({})

    assert.are.same({}, actual)
  end)

  it("returns a new table and leaves the input untouched", function()
    local actual = F.sort(numbers)

    assert.are_not.equal(numbers, actual)
    assert.are.same({ 3, 10, 1, 2 }, numbers)
  end)
end)
