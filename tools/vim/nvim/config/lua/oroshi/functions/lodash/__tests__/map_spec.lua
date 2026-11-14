describe("oroshi/functions/lodash/map", function()
  local users

  -- Shared read-only context, built once for the whole spec
  lazy_setup(function()
    users = {
      { name = "alice", age = 30 },
      { name = "bob", age = 25 },
      { name = "carol" },
    }
  end)

  it("applies a callback to every element", function()
    local actual = F.map({ 1, 2, 3 }, function(n)
      return n * 2
    end)

    assert.are.same({ 2, 4, 6 }, actual)
  end)

  it("passes the value and the key to the callback", function()
    local actual = F.map({ "a", "b" }, function(value, key)
      return value .. key
    end)

    assert.are.same({ "a1", "b2" }, actual)
  end)

  it("returns the value of a key name", function()
    local actual = F.map(users, "name")

    assert.are.same({ "alice", "bob", "carol" }, actual)
  end)

  it("skips the elements missing the key name", function()
    local actual = F.map(users, "age")

    assert.are.same({ 30, 25 }, actual)
  end)

  it("returns an empty table for an empty table", function()
    local actual = F.map({}, "name")

    assert.are.same({}, actual)
  end)

  it("returns a new table and leaves the input untouched", function()
    local actual = F.map(users, "name")

    assert.are_not.equal(users, actual)
    assert.are.equal(3, #users)
    assert.are.equal("alice", users[1].name)
  end)
end)
