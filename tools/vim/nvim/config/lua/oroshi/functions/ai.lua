local M = {}

-- aiPromptArgs: Build the arguments of an AI command, with the prompt read from a file
-- @param args table - Arguments of the command
-- @param textFile string - Path of the file holding the prompt
-- @return table - New list of arguments, ending with --text-file <path>
M.aiPromptArgs = function(args, textFile)
  return F.concat(args, { "--text-file", textFile })
end

-- aiPrompt: Run an AI command with a prompt and execute callback with the answer
-- @param command string - The command to run, that accepts --text-file
-- @param args table - Arguments of the command, such as the model
-- @param prompt string - The prompt to send to the AI
-- @param onSuccess function - Callback function called with the AI response text
M.aiPrompt = function(command, args, prompt, onSuccess)
  local textFile = vim.fn.tempname()
  vim.fn.writefile(F.split(prompt, "\n"), textFile)

  F.setThinkingIndicator(true)

  F.run(command, {
    args = M.aiPromptArgs(args, textFile),
    onSuccess = function(output)
      vim.fn.delete(textFile)
      F.setThinkingIndicator(false)
      onSuccess(output.stdout)
    end,
    onError = function(output)
      vim.fn.delete(textFile)
      F.setThinkingIndicator(false)
      F.error(F.isEmpty(output.stderr) and output.stdout or output.stderr)
    end,
  })
end

return M
