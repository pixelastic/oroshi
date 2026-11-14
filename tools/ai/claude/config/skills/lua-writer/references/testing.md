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
- One nested `describe` per function, when the module holds several. Prefer one
  file per function, so the spec needs no nested `describe`
- One `it` per behavior, named with what happens
  (`reloads the module instead of returning the cached one`)
- Arrange, act, then assert, separated by blank lines
- Name the result `actual` and compare it to `expected`
- One assertion per test, or a few that describe the same behavior

```lua
describe("oroshi/functions/lodash/compact", function()
  it("removes nil and false values", function()
    local input = { 1, false, 2 }

    local actual = F.compact(input)

    assert.are.same({ 1, 2 }, actual)
  end)
end)
```

## Case tables

When a function has many input and output pairs, list them in a table and
generate one `it` per case with `it_each(cases, callback)`. `it_each` is a
global defined in `bustedHelper.lua`. Busted has no built-in `it.each`.

- One case table per function, named `cases`
- Each case has a `title`, named inputs and a named `expected`
- `title` names the `it`. Make it unique and describe the case, since a failure
  shows only the title
- The callback receives the case, runs the function and asserts
- Write a standalone `it` for a case that needs its own setup

```lua
describe("oroshi/functions/lodash/startsWith", function()
  local cases = {
    { title = "matches a prefix", input = "hello", prefix = "he", expected = true },
    { title = "rejects a non-prefix", input = "hello", prefix = "lo", expected = false },
    { title = "matches plain text, not patterns", input = "a.c", prefix = "a.", expected = true },
  }

  it_each(cases, function(case)
    local actual = F.startsWith(case.input, case.prefix)

    assert.are.equal(case.expected, actual)
  end)
end)
```

## Shared context

Build read-only data once with `lazy_setup`, and never mutate it in a test.
Build the input inside the test for helpers that mutate it.

```lua
describe("oroshi/functions/lodash", function()
  local helpers

  lazy_setup(function()
    helpers = O_require("oroshi/functions/lodash")
  end)

  it("loads a helper", function()
    assert.is_function(helpers.startsWith)
  end)
end)
```

## Function return values

Functions such as `gsub` return several values. Bind the first one with
`local actual = ...`. Never pass the call directly as the last argument of
another call, since the extra values become arguments.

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
