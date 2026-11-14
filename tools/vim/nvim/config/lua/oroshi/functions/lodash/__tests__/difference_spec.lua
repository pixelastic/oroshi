describe("oroshi/functions/lodash/difference", function()
  local reference

  -- Shared read-only context, built once for the whole spec
  lazy_setup(function()
    reference = { 1, 2, 2, 3, 4 }
  end)

  local cases = {
    { title = "removes the values found in the comparison", comparison = { 2, 4 }, expected = { 1, 3 } },
    { title = "keeps duplicates of the reference", comparison = { 3 }, expected = { 1, 2, 2, 4 } },
    {
      title = "ignores comparison values missing from the reference",
      comparison = { 9 },
      expected = { 1, 2, 2, 3, 4 },
    },
    { title = "returns a copy for an empty comparison", comparison = {}, expected = { 1, 2, 2, 3, 4 } },
    { title = "returns an empty table when everything is removed", comparison = { 1, 2, 3, 4 }, expected = {} },
  }

  it_each(cases, function(case)
    local actual = F.difference(reference, case.comparison)

    assert.are.same(case.expected, actual)
  end)

  it("returns an empty table for an empty reference", function()
    local actual = F.difference({}, { 1 })

    assert.are.same({}, actual)
  end)

  it("returns a new table and leaves the inputs untouched", function()
    local comparison = { 2 }

    local actual = F.difference(reference, comparison)

    assert.are_not.equal(reference, actual)
    assert.are.same({ 1, 2, 2, 3, 4 }, reference)
    assert.are.same({ 2 }, comparison)
  end)
end)
