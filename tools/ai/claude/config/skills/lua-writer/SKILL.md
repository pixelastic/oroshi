---
name: lua-writer
description: Use when writing or modifying Lua code. Apply when adding functions, fixing bugs, or implementing features.
---

# Lua Writer

## Overview

Write Lua code consistent with my conventions.

Most Lua code lives in the Neovim config and runs on Lua 5.1/LuaJIT. `stylua`
and `selene` handle formatting and unused variables, so this skill covers only
what they cannot check.

## Core Workflow

### Step 1 — Place the file

**Goal:** Correct path and name.

**Exit criterion:** File exists at correct path with correct name.

- Neovim code lives in `tools/vim/nvim/config/lua/oroshi/`
- Name files in camelCase (`hasGoTemplateSyntax.lua`), or `init.lua` for a
  folder entry point
- All specs are located in a `__tests__` folder, sibling of the file they test,
  named `<module>_spec.lua`

#### Structure example

```text
oroshi/
  filetypes/
    __tests__/
      go_spec.lua
    go.lua
  functions/
    __tests__/
      lodash_spec.lua
    lodash.lua
```

### Step 2 — TDD: Write a failing test

**Goal:** Ensure the bug/feature has a failing test first.

**Exit criterion:** Test fails.

Write a failing test for the bug or missing feature you want to implement.

- Use `lua-test <filepath>` to run the tests
- See [Testing](./references/testing.md) for full examples

```lua
describe("oroshi/functions/lodash", function()
  describe("compact", function()
    it("removes nil and false values", function()
      local actual = F.compact({ 1, false, 2 })

      assert.are.same({ 1, 2 }, actual)
    end)
  end)
end)
```

### Step 3 — Make it work

**Goal:** Write the minimal code to make the failing test pass.

**Exit criterion:** Test is green.

Write the simplest code that makes the test pass. No patterns yet — just correct
behavior.

- Use `lua-test <filepath>` to run the tests

### Step 4 — Refactor

**Goal:** Apply structural and style patterns without changing behavior.

**Exit criterion:** Tests still pass after refactor.

| Pattern                              | Rule                                                                       |
| ------------------------------------ | -------------------------------------------------------------------------- |
| Return early                         | No avoidable nesting                                                       |
| [Style](./references/style.md)       | `local M = {}` modules; camelCase; `O_require`; `F` helpers before `vim.*` |
| [Comments](./references/comments.md) | How to write inline comments and function docs                             |

```lua
local M = {}

-- lastSegment: Get the last segment of a slash-separated path
M.lastSegment = function(path)
  return F.last(F.split(path, "/"))
end

return M
```

- Use `lua-test <filepath>` to confirm tests still pass

### Step 5 — Lint

**Goal:** Ensure code follows best practices.

**Exit criterion:** Lint passes.

- Use `lua-lint --fix <filepath>` to fix common issues and see remaining ones
- Fix **every** violation, including pre-existing ones.

## Common Rationalizations

| Rationalization                                    | Reality                                                     |
| -------------------------------------------------- | ----------------------------------------------------------- |
| "It's only two levels of if/else, it's ok."        | No it's not. Return early, always.                          |
| "`require` is shorter, and it works"               | `require` caches, so edits need a restart. Use `O_require`. |
| "`vim.tbl_map` is fine here"                       | Check `F` first. Use `vim.*` only when `F` has no helper.   |
| "I'll indent / quote this by hand to match nearby" | `stylua` decides. Run `lua-lint --fix`.                     |
| "This one test can live next to the source"        | Specs go in `__tests__/<module>_spec.lua`, always.          |

## Checklist

- [ ] Return early — no avoidable nesting
- [ ] Tests pass after step 3
- [ ] Tests still pass after refactor
- [ ] Module is `local M = {}`, functions are fields, ends with `return M`
- [ ] Names are camelCase
- [ ] `O_require` used instead of `require` for oroshi modules
- [ ] `F` helper used when one exists
- [ ] Specs in `__tests__/<module>_spec.lua`
- [ ] Existing comments preserved
- [ ] Comments follow [Comments](./references/comments.md)
- [ ] `lua-lint --fix <filepath>` run after changes
