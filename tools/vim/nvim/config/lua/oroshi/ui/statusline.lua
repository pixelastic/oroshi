local hl = F.hl

-- Statusline
vim.opt.laststatus = 3 -- One global statusline instead of one per window
vim.opt.showmode = false -- Hide bottom line with mode
vim.opt.statusline = "%!v:lua.O_STATUSLINE.main()" -- Use custom function

-- Statusline methods
O_STATUSLINE = {
  -- main: What is being passed to vim.opt.statusline
  main = function()
    local add = O_STATUSLINE.add
    local statusline = {}

    -- Mode
    local mode = O_STATUSLINE.getMode()
    local modeBg = mode.hl.bg -- Need to be stored statically

    -- Project & file
    local fileData = O_STATUSLINE.getFileData()

    -- File
    local file = fileData.file
    -- Highlight based on file status
    local isReadonly = vim.bo.readonly
    local hasUnsavedChanges = vim.bo.modified
    local isNoName = F.isNoName()
    local fileHighlight = O.colors.statusline.filepathDefault
    if isReadonly then
      fileHighlight = O.colors.statusline.filepathReadonly
    end
    if hasUnsavedChanges then
      fileHighlight = O.colors.statusline.filepathUnsavedChanges
    end
    if isNoName then
      fileHighlight = O.colors.statusline.filepathNoName
    end

    -- Context badge
    local projectBadge = fileData.projectBadge
    local worktreeBadge = fileData.worktreeBadge

    -- Mode
    add(statusline, mode.content, mode.hl)
    add(statusline, O.icons["badge-separator"], { fg = modeBg, bg = projectBadge.hl.bg })

    -- Project Badge
    add(statusline, projectBadge.content, projectBadge.hl)

    -- Worktree Badge (if present)
    if worktreeBadge then
      add(statusline, O.icons["badge-separator"], { fg = projectBadge.hl.bg, bg = worktreeBadge.hl.bg })
      add(statusline, worktreeBadge.content, worktreeBadge.hl)
      add(statusline, O.icons["badge-separator"], { fg = worktreeBadge.hl.bg })
    else
      add(statusline, O.icons["badge-separator"], { fg = projectBadge.hl.bg })
    end

    -- Filepath
    add(statusline, file.content, fileHighlight)

    -- Separator
    add(statusline, "%<%=")

    -- We build a collection of what to display, with its colors, and then
    -- display it in order, with the right overlapping
    local rightStatusbar = {}

    -- Percentage in file + current line / total lines
    add(statusline, "%l/%L %3p%% ")

    -- Number of lines selected
    local selectedLinesCount = O_STATUSLINE.countSelectedLines()
    if selectedLinesCount then
      F.append(rightStatusbar, {
        content = "x" .. selectedLinesCount,
        hl = O.colors.statusline.visual,
      })
    end

    -- Encoding
    local fileencoding = vim.bo.fileencoding ~= "" and vim.bo.fileencoding or vim.o.encoding
    if fileencoding ~= "utf-8" then
      F.append(rightStatusbar, {
        content = O.icons.nvim.statusline.encoding .. fileencoding,
        hl = O.colors.statusline.fileencoding,
      })
    end

    -- Recording macro
    if O.statusline.macroName then
      F.append(rightStatusbar, {
        content = O.icons.nvim.statusline.macro .. O.statusline.macroName,
        hl = O.colors.statusline.macro,
      })
    end

    -- AI thinking
    local aiIsThinking = F.get(O, "statusline.ai.isThinking")
    if aiIsThinking then
      F.append(rightStatusbar, {
        content = O.icons.nvim.statusline["ai-thinking"],
        hl = O.colors.statusline.ai,
      })
    end

    -- Filetype
    local filetype = vim.bo.filetype
    F.append(rightStatusbar, {
      content = filetype,
      hl = O.colors.statusline.filetype,
    })

    -- LSP loading
    local bufferId = F.bufferId()
    local lspStatus = F.get(O, "statusline.lsp.buf" .. bufferId) or "off"
    local lspColor = O.colors.statusline.lsp[lspStatus]
    F.append(rightStatusbar, {
      content = O.icons.nvim.statusline.lsp,
      hl = lspColor,
    })

    -- Copilot
    local isCopilotLoaded = O.statusline.copilotLoaded
    local isCopilotDisabled = vim.b.statuslineCopilotDisabled
    local copilotColor = O.colors.statusline.copilotEnabled
    if not isCopilotLoaded then
      copilotColor = O.colors.statusline.copilotNotLoaded
    end
    if isCopilotDisabled then
      copilotColor = O.colors.statusline.copilotDisabled
    end
    F.append(rightStatusbar, {
      content = O.icons.nvim.statusline.copilot,
      hl = copilotColor,
    })

    local separatorBg = "gray-8"
    for _, item in ipairs(rightStatusbar) do
      add(statusline, O.icons.nvim.statusline.separator, { fg = item.hl.bg, bg = separatorBg })
      add(statusline, " " .. item.content .. " ", item.hl)
      separatorBg = item.hl.bg
    end

    -- Foldmarker
    -- local foldmethod = vim.wo.foldmethod
    -- local foldSymbolMap = { manuel = 'M', marker = '{', syntax = 'S', indent = '▸', expr = '󰊕 ' }
    -- local foldSymbol = foldSymbolMap[foldmethod] or '?'
    -- add(statusline, '  ' .. foldSymbol)

    -- Ruler
    -- add(statusline, '  %2.c:%2.l %2p%%')
    -- add(statusline, '  0x%2.B')

    return table.concat(statusline, "")
  end,

  -- add: Add an element to the statusline
  add = function(statusline, content, highlight)
    -- Usage :
    -- add(statusline, ' NORMAL ', { bg = 'BLACK', fg = 'WHITE' })
    if not highlight then
      highlight = {}
    end

    -- Define a highlight group based on the "slot" in the statusbar
    local slotNumber = #statusline + 1
    local highlightName = "StatuslineSlot" .. slotNumber
    hl(highlightName, "none", highlight)

    local coloredContent = F.color(content, highlightName)

    F.append(statusline, coloredContent)
  end,

  -- getMode: Get informations about current mode
  getMode = function()
    -- Usage:
    -- getMode()
    -- => {
    --     content = 'NORMAL',
    --     hl = {
    --       bg = 'BLACK',
    --       fg = 'WHITE_LIGHT,
    --       bold = true
    --     }
    --   }

    -- NvimTree mode
    if O_STATUSLINE.isNvimTree() then
      return {
        content = O.icons.nvim.statusline.tree,
        hl = {
          bg = "green-9",
          fg = "yellow",
        },
      }
    end

    -- All regular modes
    local modes = {
      n = {
        content = " N ",
        hl = O.colors.statusline.normal,
      },
      i = {
        content = " I ",
        hl = O.colors.statusline.insert,
      },
      v = {
        content = " V ",
        hl = O.colors.statusline.visual,
      },
      s = {
        content = " S ",
        hl = O.colors.statusline.search,
      },
      c = {
        content = " C ",
        hl = O.colors.statusline.command,
      },
    }

    -- Guess current mode
    local modeKey = vim.fn.mode()
    if F.isVisualMode() then
      -- All visual selection (grid or full line) are visual
      modeKey = "v"
    end
    if F.isSearchMode() then
      -- Dissociate command (:) from search (/)
      modeKey = "s"
    end

    -- Pick right mode
    local mode = modes[modeKey] or { content = "UNKNOWN", hl = O.colors.statusline.unknown }

    return mode
  end,

  -- getFileData: Get information about current file
  getFileData = function()
    -- Stores info in buffer, so it is only called once per buffer
    -- Usage:
    -- getFileData()
    -- => {
    --       project = {
    --         content = 'x oroshi',
    --         hl = {
    --           bg = 'GREEN',
    --           fg = 'WHITE'
    --         }
    --       },
    --       file = {
    --         content = 'config/vim/…/statusline.lua',
    --       }
    --   }

    -- If this is a special buffer (healtcheck, CodeCompanion, etc.), we return
    -- early
    local specialBufferData = O_STATUSLINE.specialBufferData()
    if specialBufferData then
      return specialBufferData
    end

    -- Which file to check?
    local rawFilepath = vim.fn.expand("%:p")

    -- For a [No Name] buffer
    if F.isNoName() then
      rawFilepath = vim.fn.getcwd() .. "/[No Name]"
    end

    -- For NvimTree, we display the current selected folder
    if O_STATUSLINE.isNvimTree() then
      rawFilepath = O.nvimtree.currentDirectory
      vim.b.statuslineFileData = nil -- No cache for this buffer
    end

    -- Check in buffer cache first
    if vim.b.statuslineFileData then
      return vim.b.statuslineFileData
    end

    -- Context badge (project + optional worktree)
    local contextBadge = O_STATUSLINE.getContextBadge(rawFilepath)
    local projectBadge = contextBadge.projectBadge
    local worktreeBadge = contextBadge.worktreeBadge

    -- Context root for filepath computation
    local rawDirpath = vim.fn.fnamemodify(rawFilepath, ":h")
    local contextRoot = vim.fn.systemlist("context-root " .. vim.fn.shellescape(rawDirpath))[1] or ""

    -- Filepath
    local relativePath = F.removePrefix(rawFilepath, contextRoot):gsub("^/", "")
    local simplifiedPath = vim.fn.systemlist(
      "simplify-path " .. vim.fn.shellescape(relativePath) .. " 3" -- Keep only three levels
    )[1]
    local fileContent = " " .. simplifiedPath
    local file = {
      content = fileContent,
    }

    -- Save in cache
    local statuslineFileData = {
      projectBadge = projectBadge,
      worktreeBadge = worktreeBadge,
      contextRoot = contextRoot,
      file = file,
    }
    vim.b.statuslineFileData = statuslineFileData
    return statuslineFileData
  end,

  -- getContextBadge: Get project badge and optional worktree badge for a filepath
  getContextBadge = function(filepath)
    -- Project badge
    local projectName = vim.fn.systemlist("project-name " .. vim.fn.shellescape(filepath))[1]
    local projectData = O_STATUSLINE.getProjectData(projectName)
    -- Icon with name string
    local projectContent = projectData.icon
    if projectData.hideNameInPrompt == false then
      projectContent = projectContent .. projectData.name
    end
    local projectBadge = {
      content = " " .. projectContent .. " ",
      hl = projectData.hl,
    }

    -- Worktree badge
    local dirpath = vim.fn.fnamemodify(filepath, ":h")
    local worktreeName = vim.fn.systemlist("git-worktree-name " .. vim.fn.shellescape(dirpath))[1]
    local worktreeBadge = nil
    if worktreeName and worktreeName ~= "" then
      worktreeBadge = {
        content = " " .. worktreeName .. " ",
        hl = O.colors.statusline.worktreeBadge,
      }
    end

    return { projectBadge = projectBadge, worktreeBadge = worktreeBadge }
  end,

  -- countSelectedLines: Count the number of lines currently selected
  countSelectedLines = function()
    if not F.isVisualMode() then
      return nil
    end

    local range = F.getRange()
    local count = range.endLine - range.startLine + 1
    return count
  end,

  -- specialBufferData: Get special buffer data (e.g. NvimTree, healthcheck, etc.)
  specialBufferData = function()
    -- For healthcheck
    if vim.bo.filetype == "checkhealth" then
      return {
        file = { content = "" },
        projectBadge = {
          content = O.icons.nvim.statusline.healthcheck .. "healthcheck ",
          hl = O.colors.statusline.healthcheck,
        },
      }
    end

    -- For CodeCompanion
    if vim.bo.filetype == "codecompanion" then
      return {
        file = { content = "" },
        projectBadge = {
          content = O.icons.nvim.statusline["ai-chat"] .. "AI CHAT ",
          hl = O.colors.statusline.ai,
        },
      }
    end

    -- When nvim is used as a kitty pager
    if vim.bo.filetype == "pager" then
      return {
        file = { content = "" },
        projectBadge = {
          content = O.icons.nvim.statusline.kitty .. "KITTY ",
          hl = O.colors.statusline.kitty,
        },
      }
    end

    return nil
  end,

  -- getProjectData: Get info about a specific project, lazyloaded and cached
  getProjectData = function(projectName)
    if not projectName then
      return {
        name = "",
        path = "",
        icon = "",
        hl = {},
        hideNameInPrompt = false,
      }
    end

    -- Return cached version
    if O.projects[projectName] then
      return O.projects[projectName]
    end

    -- Read from dist/projects.json
    local distPath = vim.env.OROSHI_ROOT .. "/tools/term/zsh/config/theming/dist/projects.json"
    local projects = F.readJson(distPath)
    local defaultData = { name = "", path = "", icon = "", hl = {}, hideNameInPrompt = false }

    if not projects or not projects[projectName] then
      return defaultData
    end

    local p = projects[projectName]

    -- Stop if no path (not a filesystem project)
    if not p.path then
      return defaultData
    end

    -- Get relevant project data
    local projectData = {
      name = projectName,
      path = vim.fn.expand(p.path), -- Convert ~ to full path
      icon = p.icon or "",
      hl = {
        bg = p.background and p.background.name or "",
        fg = p.foreground and p.foreground.name or "",
      },
      hideNameInPrompt = p.hideNameInPrompt or false,
    }
    O.projects[projectName] = projectData

    return projectData
  end,

  -- isNvimTree: Check if in a nvim tree window
  isNvimTree = function()
    return vim.bo.filetype == "NvimTree"
  end,

  -- nvimTreeStatusline: Simple statusline for using NvimTree
  nvimTreeStatusline = function()
    local statusline = {}
    local add = O_STATUSLINE.add
    add(statusline, O.icons.nvim.statusline.tree, O.colors.statusline.nvimTreeSymbol)
    add(statusline, "TREE ", O.colors.statusline.nvimTreeText)
    add(statusline, O.icons["badge-separator"], O.colors.statusline.nvimTreeSeparator)
    return table.concat(statusline, "")
  end,
}

-- We make sure to clear the statuslineFileData whenever we rename the file,
-- otherwise it will keep displaying the old name
F.autocmd("BufFilePost", function()
  vim.b.statuslineFileData = nil
end)
