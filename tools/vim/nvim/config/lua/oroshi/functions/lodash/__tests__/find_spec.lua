describe("oroshi/functions/lodash/find", function()
  local users

  -- Shared read-only context, built once for the whole spec
  lazy_setup(function()
    users = {
      { name = "alice", age = 30 },
      { name = "bob", age = 25 },
      { name = "carol", age = 30 },
    }
  end)

  it("returns the first matching element", function()
    local actual = F.find(users, function(user)
      return user.age == 30
    end)

    assert.are.equal(users[1], actual)
  end)

  it("returns nil when nothing matches", function()
    local actual = F.find(users, function(user)
      return user.age == 99
    end)

    assert.is_nil(actual)
  end)

  it("returns nil for an empty table", function()
    local actual = F.find({}, function()
      return true
    end)

    assert.is_nil(actual)
  end)

  it("stops at the first match", function()
    local count = 0

    F.find(users, function(user)
      count = count + 1
      return user.name == "bob"
    end)

    assert.are.equal(2, count)
  end)

  it("passes the value, the key and the collection", function()
    local args

    F.find({ "x" }, function(value, key, collection)
      args = { value, key, collection }
    end)

    assert.are.equal("x", args[1])
    assert.are.equal(1, args[2])
    assert.are.same({ "x" }, args[3])
  end)
end)
