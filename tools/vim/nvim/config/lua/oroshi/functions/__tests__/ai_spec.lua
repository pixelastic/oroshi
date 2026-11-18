describe("oroshi/functions/ai", function()
  describe("aiPromptArgs", function()
    it("appends --text-file and the path to the arguments", function()
      local actual = F.aiPromptArgs({ "--modelId", "enablers/medium" }, "/tmp/prompt")

      assert.are.same({ "--modelId", "enablers/medium", "--text-file", "/tmp/prompt" }, actual)
    end)

    it("does not modify the given arguments", function()
      local args = { "--modelId", "enablers/medium" }

      F.aiPromptArgs(args, "/tmp/prompt")

      assert.are.same({ "--modelId", "enablers/medium" }, args)
    end)
  end)
end)
