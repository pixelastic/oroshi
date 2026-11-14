describe("oroshi/functions/lodash/each", function()
  local items

  -- Shared read-only context, built once for the whole spec
  lazy_setup(function()
    items = { "a", "b", "c", "d" }
  end)

  it("calls the callback on every element in order", function()
    local seen = {}

    F.each(items, function(value)
      table.insert(seen, value)
    end)

    assert.are.same({ "a", "b", "c", "d" }, seen)
  end)

  it("passes the value, the key and the collection", function()
    local calls = {}

    F.each({ "x" }, function(value, key, collection)
      table.insert(calls, { value, key, collection })
    end)

    assert.are.equal(1, #calls)
    assert.are.equal("x", calls[1][1])
    assert.are.equal(1, calls[1][2])
    assert.are.equal(1, #calls[1][3])
  end)

  it("iterates over dictionary keys", function()
    local seen = {}

    F.each({ a = 1, b = 2 }, function(value, key)
      seen[key] = value
    end)

    assert.are.same({ a = 1, b = 2 }, seen)
  end)

  it("stops when the callback returns false", function()
    local count = 0

    F.each(items, function(value)
      count = count + 1
      return value ~= "b"
    end)

    assert.are.equal(2, count)
  end)

  it("keeps going when the callback returns nil", function()
    local count = 0

    F.each(items, function()
      count = count + 1
      return nil
    end)

    assert.are.equal(4, count)
  end)

  it("does not call the callback on an empty table", function()
    local count = 0

    F.each({}, function()
      count = count + 1
    end)

    assert.are.equal(0, count)
  end)
end)
