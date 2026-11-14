describe("oroshi/functions/lodash/append", function()
  local cases = {
    { title = "adds an element at the end", input = { 1, 2 }, item = 3, expected = { 1, 2, 3 } },
    { title = "adds to an empty table", input = {}, item = "a", expected = { "a" } },
    { title = "adds a table as a single element", input = { 1 }, item = { 2, 3 }, expected = { 1, { 2, 3 } } },
  }

  it_each(cases, function(case)
    local container = F.clone(case.input)

    F.append(container, case.item)

    assert.are.same(case.expected, container)
  end)

  it("mutates the container in place", function()
    local container = { 1 }

    local actual = F.append(container, 2)

    assert.is_nil(actual)
    assert.are.same({ 1, 2 }, container)
  end)
end)
