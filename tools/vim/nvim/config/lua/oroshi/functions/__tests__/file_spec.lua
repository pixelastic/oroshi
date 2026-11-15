describe("oroshi/functions/file", function()
  describe("path helpers", function()
    local cases = {
      {
        title = "reads a nested path",
        input = "/path/to/file.lua",
        basename = "file.lua",
        dirname = "/path/to",
        extension = "lua",
        filename = "file",
      },
      {
        title = "reads a plain name",
        input = "file.lua",
        basename = "file.lua",
        dirname = vim.fn.getcwd(),
        extension = "lua",
        filename = "file",
      },
      {
        title = "reads a path without extension",
        input = "/path/to/Makefile",
        basename = "Makefile",
        dirname = "/path/to",
        extension = "",
        filename = "Makefile",
      },
      {
        title = "reads a dotfile",
        input = "/path/to/.bashrc",
        basename = ".bashrc",
        dirname = "/path/to",
        extension = "",
        filename = ".bashrc",
      },
      {
        title = "keeps only the last extension",
        input = "/path/to/archive.tar.gz",
        basename = "archive.tar.gz",
        dirname = "/path/to",
        extension = "gz",
        filename = "archive.tar",
      },
    }

    for _, name in ipairs({ "basename", "dirname", "extension", "filename" }) do
      describe(name, function()
        it_each(cases, function(case)
          local actual = F[name](case.input)

          assert.are.equal(case[name], actual)
        end)
      end)
    end
  end)

  describe("absolute", function()
    local cases = {
      { title = "keeps an absolute path", input = { "/path/to/file.lua" }, expected = "/path/to/file.lua" },
      { title = "joins parts with a slash", input = { "/path", "to", "file.lua" }, expected = "/path/to/file.lua" },
      { title = "simplifies dot segments", input = { "/path/./to/../file.lua" }, expected = "/path/file.lua" },
      { title = "expands the home folder", input = { "~/file.lua" }, expected = vim.fn.expand("~") .. "/file.lua" },
    }

    it_each(cases, function(case)
      local actual = F.absolute(unpack(case.input))

      assert.are.equal(case.expected, actual)
    end)
  end)

  describe("shellEscape", function()
    local cases = {
      { title = "quotes a plain path", input = "file.txt", expected = "'file.txt'" },
      { title = "quotes spaces", input = "with spaces.txt", expected = "'with spaces.txt'" },
      { title = "escapes single quotes", input = "it's.txt", expected = "'it'\\''s.txt'" },
      { title = "quotes shell metacharacters", input = "a;b$c.txt", expected = "'a;b$c.txt'" },
    }

    it_each(cases, function(case)
      local actual = F.shellEscape(case.input)

      assert.are.equal(case.expected, actual)
    end)
  end)

  describe("fileEscape", function()
    local cases = {
      { title = "keeps a plain path", input = "path/file.txt", expected = "path/file.txt" },
      { title = "escapes spaces", input = "with spaces.txt", expected = "with\\ spaces.txt" },
      { title = "escapes special characters", input = "a%b#c.txt", expected = "a\\%b\\#c.txt" },
    }

    it_each(cases, function(case)
      local actual = F.fileEscape(case.input)

      assert.are.equal(case.expected, actual)
    end)
  end)

  describe("readJson", function()
    local tempPaths = {}

    -- writeTemp: Write content to a temp file that is removed after the describe
    local function writeTemp(content)
      local path = vim.fn.tempname()
      vim.fn.writefile(F.split(content, "\n"), path)
      table.insert(tempPaths, path)
      return path
    end

    lazy_teardown(function()
      for _, path in ipairs(tempPaths) do
        F.deleteFile(path)
      end
    end)

    it("parses a valid file", function()
      local path = writeTemp('{"name": "oroshi", "list": [1, 2]}')

      local actual = F.readJson(path)

      assert.are.same({ name = "oroshi", list = { 1, 2 } }, actual)
    end)

    it("parses a file spread over several lines", function()
      local path = writeTemp('{\n  "name": "oroshi"\n}')

      local actual = F.readJson(path)

      assert.are.same({ name = "oroshi" }, actual)
    end)

    it("returns nil for a missing file", function()
      local actual = F.readJson(vim.fn.tempname())

      assert.is_nil(actual)
    end)

    it("returns nil for invalid JSON", function()
      local path = writeTemp("{ not json")

      local actual = F.readJson(path)

      assert.is_nil(actual)
    end)
  end)
end)
