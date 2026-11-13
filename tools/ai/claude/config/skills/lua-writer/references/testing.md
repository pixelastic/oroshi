# Lua Testing

Specs use [busted](https://lunarmodules.github.io/busted/) and run through
Neovim (`lua-test <filepath>`), so `vim`, `F`, `O` and `O_require` are available
without setup.

## File location and naming

- Put specs in a `__tests__` folder, sibling of the module
- Name the spec `<module>_spec.lua` (`globals.lua` →
  `__tests__/globals_spec.lua`)

## Structure

- One top-level `describe` named after the module path
- One nested `describe` per function
- One `it` per behavior, named with what happens
  (`reloads the module instead of returning the cached one`)
- Arrange, act, then assert, separated by blank lines
- Name the result `actual` and compare it to `expected`

```lua
describe("oroshi/functions/lodash", function()
  describe("compact", function()
    it("removes nil and false values", function()
      local input = { 1, false, 2 }

      local actual = F.compact(input)

      assert.are.same({ 1, 2 }, actual)
    end)
  end)
end)
```

## Assertions

- Use `assert.are.same` to compare tables by value
- Use `assert.are.equal` to compare identity or primitives
- Use `assert.is_nil`, `assert.is_table` and `assert.is_function` for types

## Testing errors

Wrap the call in `pcall` and assert on the result.

```lua
it("raises on invalid input", function()
  local ok, actual = pcall(myFunction, nil)

  assert.is_false(ok)
  assert.is_string(actual)
end)
```

## Isolating state

Reset what the test changes. `O_require` reloads a module, so set
`package.loaded["oroshi.<module>"]` back after a test that fakes it.
