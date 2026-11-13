describe("oroshi/globals", function()
  describe("O_require", function()
    it("reloads the module instead of returning the cached one", function()
      package.loaded["oroshi.functions.lodash.strings"] = { stale = true }

      local actual = O_require("oroshi/functions/lodash/strings")

      assert.is_nil(actual.stale)
      assert.are.equal(actual, package.loaded["oroshi.functions.lodash.strings"])
    end)
  end)

  describe("O", function()
    it("holds the shared state tables", function()
      assert.is_table(O.colors)
      assert.is_table(O.statusline)
      assert.is_table(O.dependencies.lspServers)
    end)
  end)

  describe("F", function()
    it("merges the functions of every oroshi/functions module", function()
      assert.is_table(F)
      assert.is_not_nil(next(F))
    end)
  end)
end)
