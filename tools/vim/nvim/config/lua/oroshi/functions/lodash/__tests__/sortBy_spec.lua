describe("oroshi/functions/lodash/sortBy", function()
  local users

  -- Shared read-only context, built once for the whole spec
  lazy_setup(function()
    users = {
      { name = "carol", age = 41 },
      { name = "alice", age = 30 },
      { name = "bob", age = 25 },
    }
  end)

  local cases = {
    {
      title = "sorts by a key name",
      by = "age",
      expected = { "bob", "alice", "carol" },
    },
    {
      title = "sorts by a string key",
      by = "name",
      expected = { "alice", "bob", "carol" },
    },
    {
      title = "sorts by a callback",
      by = function(user)
        return -user.age
      end,
      expected = { "carol", "alice", "bob" },
    },
  }

  it_each(cases, function(case)
    local sorted = F.sortBy(users, case.by)

    local actual = F.map(sorted, "name")

    assert.are.same(case.expected, actual)
  end)

  it("does not mutate the input", function()
    local expected = F.map(users, "name")

    F.sortBy(users, "age")

    local actual = F.map(users, "name")

    assert.are.same(expected, actual)
  end)

  it("returns a new table", function()
    local actual = F.sortBy(users, "age")

    assert.are_not.equal(users, actual)
  end)

  it("returns an empty table for an empty collection", function()
    local actual = F.sortBy({}, "age")

    assert.are.same({}, actual)
  end)
end)
