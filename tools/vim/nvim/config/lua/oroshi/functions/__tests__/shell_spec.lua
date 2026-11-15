describe("oroshi/functions/shell", function()
  local timeout = 5000

  -- runAndWait: Run the command and wait for the success or error callback
  -- Returns { kind = "success" | "error", output = table }
  local function runAndWait(command, args)
    local result
    F.run(command, {
      args = args,
      onSuccess = function(output)
        result = { kind = "success", output = output }
      end,
      onError = function(output)
        result = { kind = "error", output = output }
      end,
    })
    local isDone = vim.wait(timeout, function()
      return result ~= nil
    end)

    assert.is_true(isDone, "run did not call any callback in time")
    return result
  end

  describe("run", function()
    describe("$VAR expansion", function()
      before_each(function()
        vim.uv.os_setenv("ORO_SPEC_COMMAND", "echo")
        vim.uv.os_setenv("ORO_SPEC_WORD", "expanded")
        vim.uv.os_setenv("ORO_SPEC_PREFIX", "ec")
        vim.uv.os_setenv("ORO_SPEC_SUFFIX", "ho")
      end)

      after_each(function()
        vim.uv.os_unsetenv("ORO_SPEC_COMMAND")
        vim.uv.os_unsetenv("ORO_SPEC_WORD")
        vim.uv.os_unsetenv("ORO_SPEC_PREFIX")
        vim.uv.os_unsetenv("ORO_SPEC_SUFFIX")
        vim.uv.os_unsetenv("ORO_SPEC_UNSET")
      end)

      it("expands a variable in the command", function()
        local actual = runAndWait("$ORO_SPEC_COMMAND", { "hello" })

        assert.are.equal("success", actual.kind)
        assert.are.equal("hello", actual.output.stdout)
      end)

      it("expands several variables", function()
        local actual = runAndWait("$ORO_SPEC_PREFIX$ORO_SPEC_SUFFIX", { "hello" })

        assert.are.equal("success", actual.kind)
        assert.are.equal("hello", actual.output.stdout)
      end)

      it("replaces an unset variable with an empty string", function()
        local actual = runAndWait("echo$ORO_SPEC_UNSET", { "hello" })

        assert.are.equal("success", actual.kind)
        assert.are.equal("hello", actual.output.stdout)
      end)

      it("does not expand variables in the args", function()
        local actual = runAndWait("echo", { "$ORO_SPEC_WORD" })

        assert.are.equal("$ORO_SPEC_WORD", actual.output.stdout)
      end)
    end)

    describe("onSuccess", function()
      it("receives the trimmed stdout and the exit code", function()
        local actual = runAndWait("echo", { "hello" })

        assert.are.equal("success", actual.kind)
        assert.are.same({ stdout = "hello", stderr = "", code = 0 }, actual.output)
      end)
    end)

    describe("onError", function()
      it("receives the trimmed stderr and the exit code", function()
        local actual = runAndWait("sh", { "-c", "echo oops >&2; exit 3" })

        assert.are.equal("error", actual.kind)
        assert.are.same({ stdout = "", stderr = "oops", code = 3 }, actual.output)
      end)

      it("is called for a command that does not exist", function()
        local actual = runAndWait("oroshi-spec-no-such-command", {})

        assert.are.equal("error", actual.kind)
        assert.are_not.equal(0, actual.output.code)
      end)
    end)

    describe("default callbacks", function()
      it("does not raise without options", function()
        local ok = pcall(F.run, "true")
        vim.wait(200)

        assert.is_true(ok)
      end)
    end)
  end)
end)
