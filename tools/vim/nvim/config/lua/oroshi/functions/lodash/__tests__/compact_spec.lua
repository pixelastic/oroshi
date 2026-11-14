describe("oroshi/functions/lodash/compact", function()
  local input

  -- Shared read-only context, built once for the whole spec
  lazy_setup(function()
    input = { 0, false, 1, "", "a", false, { 2 } }
  end)

  it("removes false values", function()
    local actual = F.compact({ 1, false, 2 })

    assert.are.same({ 1, 2 }, actual)
  end)

  it("keeps 0 and the empty string", function()
    local actual = F.compact(input)

    assert.are.same({ 0, 1, "", "a", { 2 } }, actual)
  end)

  it("returns an empty table when everything is falsy", function()
    local actual = F.compact({ false, false })

    assert.are.same({}, actual)
  end)

  it("returns a new table and leaves the input untouched", function()
    local expected = F.clone(input)

    local actual = F.compact(input)

    assert.are_not.equal(input, actual)
    assert.are.same(expected, input)
  end)
end)
