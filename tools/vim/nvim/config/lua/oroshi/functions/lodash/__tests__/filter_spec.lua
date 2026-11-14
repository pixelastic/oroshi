describe("oroshi/functions/lodash/filter", function()
  local numbers

  -- Shared read-only context, built once for the whole spec
  lazy_setup(function()
    numbers = { 1, 2, 3, 4, 5, 6 }
  end)

  local cases = {
    {
      title = "keeps the elements matching the predicate",
      predicate = function(n)
        return n % 2 == 0
      end,
      expected = { 2, 4, 6 },
    },
    {
      title = "returns an empty table when nothing matches",
      predicate = function(n)
        return n > 10
      end,
      expected = {},
    },
    {
      title = "returns every element when all match",
      predicate = function()
        return true
      end,
      expected = { 1, 2, 3, 4, 5, 6 },
    },
    {
      title = "treats truthy values as a match",
      predicate = function(n)
        return n > 4 and "yes" or nil
      end,
      expected = { 5, 6 },
    },
  }

  it_each(cases, function(case)
    local actual = F.filter(numbers, case.predicate)

    assert.are.same(case.expected, actual)
  end)

  it("returns an empty table for an empty table", function()
    local actual = F.filter({}, function()
      return true
    end)

    assert.are.same({}, actual)
  end)

  it("returns a new table and leaves the input untouched", function()
    local actual = F.filter(numbers, function()
      return true
    end)

    assert.are_not.equal(numbers, actual)
    assert.are.same({ 1, 2, 3, 4, 5, 6 }, numbers)
  end)
end)
