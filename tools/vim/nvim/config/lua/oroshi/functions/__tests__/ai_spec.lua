describe("oroshi/functions/ai", function()
  describe("aiPromptArgs", function()
    it("appends --file and the path to the arguments", function()
      local actual = F.aiPromptArgs({ "--modelId", "anthropic/small" }, "/tmp/prompt")

      assert.are.same({ "--modelId", "anthropic/small", "--file", "/tmp/prompt" }, actual)
    end)

    it("does not modify the given arguments", function()
      local args = { "--modelId", "anthropic/small" }

      F.aiPromptArgs(args, "/tmp/prompt")

      assert.are.same({ "--modelId", "anthropic/small" }, args)
    end)
  end)
end)
