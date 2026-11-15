describe("bustedHelper", function()
  describe("scratchBuffer", function()
    local firstBuffer
    local secondBuffer

    describe("when a describe block uses it", function()
      local scratch = scratchBuffer({ "alpha", "beta" })

      lazy_setup(function()
        firstBuffer = scratch.bufnr
      end)

      it("creates a buffer holding the given lines", function()
        local actual = vim.api.nvim_buf_get_lines(scratch.bufnr, 0, -1, false)

        assert.are.same({ "alpha", "beta" }, actual)
      end)

      it("makes the buffer current", function()
        local actual = vim.api.nvim_get_current_buf()

        assert.are.equal(scratch.bufnr, actual)
      end)

      it("lets functions read the current buffer", function()
        local actual = vim.api.nvim_buf_get_lines(0, 0, 1, false)

        assert.are.same({ "alpha" }, actual)
      end)
    end)

    describe("when another describe block uses it", function()
      local scratch = scratchBuffer({ "gamma" })

      lazy_setup(function()
        secondBuffer = scratch.bufnr
      end)

      it("does not leak the previous buffer", function()
        local actual = vim.api.nvim_buf_get_lines(0, 0, -1, false)

        assert.are.same({ "gamma" }, actual)
        assert.are_not.equal(firstBuffer, secondBuffer)
      end)
    end)

    describe("after the describe blocks using it are done", function()
      it("removes the first buffer", function()
        assert.is_false(vim.api.nvim_buf_is_valid(firstBuffer))
      end)

      it("removes the second buffer", function()
        assert.is_false(vim.api.nvim_buf_is_valid(secondBuffer))
      end)
    end)
  end)
end)
