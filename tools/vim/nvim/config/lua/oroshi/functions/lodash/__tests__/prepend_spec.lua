describe("oroshi/functions/lodash/prepend", function()
  local cases = {
    { title = "adds an element at the start", input = { 2, 3 }, item = 1, expected = { 1, 2, 3 } },
    { title = "adds to an empty table", input = {}, item = "a", expected = { "a" } },
    { title = "adds a table as a single element", input = { 1 }, item = { 2, 3 }, expected = { { 2, 3 }, 1 } },
  }

  it_each(cases, function(case)
    local container = F.clone(case.input)

    F.prepend(container, case.item)

    assert.are.same(case.expected, container)
  end)

  it("mutates the container in place", function()
    local container = { 2 }

    local actual = F.prepend(container, 1)

    assert.is_nil(actual)
    assert.are.same({ 1, 2 }, container)
  end)
end)
