describe("oroshi/functions/lodash/some", function()
  local numbers

  -- Shared read-only context, built once for the whole spec
  lazy_setup(function()
    numbers = { 1, 2, 3, 4 }
  end)

  local cases = {
    {
      title = "returns true when one element matches",
      predicate = function(n)
        return n == 3
      end,
      expected = true,
    },
    {
      title = "returns false when no element matches",
      predicate = function(n)
        return n > 10
      end,
      expected = false,
    },
    {
      title = "returns true when every element matches",
      predicate = function()
        return true
      end,
      expected = true,
    },
  }

  it_each(cases, function(case)
    local actual = F.some(numbers, case.predicate)

    assert.are.equal(case.expected, actual)
  end)

  it("returns false for an empty table", function()
    local actual = F.some({}, function()
      return true
    end)

    assert.is_false(actual)
  end)

  it("stops at the first match", function()
    local count = 0

    F.some(numbers, function(n)
      count = count + 1
      return n == 2
    end)

    assert.are.equal(2, count)
  end)
end)
