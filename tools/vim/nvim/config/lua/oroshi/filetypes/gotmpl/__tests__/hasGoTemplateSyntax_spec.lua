describe("oroshi/filetypes/gotmpl/hasGoTemplateSyntax", function()
  local hasGoTemplateSyntax = O_require("oroshi/filetypes/gotmpl/hasGoTemplateSyntax")
  local originalLines = F.lines

  after_each(function()
    F.lines = originalLines
  end)

  local cases = {
    { title = "detects a line starting with {{", input = { "{{ .Title }} is here" }, expected = true },
    { title = "detects a line starting with {{-", input = { "{{- if .Ok }} yes" }, expected = true },
    { title = "detects a line ending with }}", input = { "<h1>{{ .Title }}" }, expected = true },
    { title = "detects a line ending with -}}", input = { "<h1>{{ .Title -}}" }, expected = true },
    {
      title = "detects a template line among plain lines",
      input = { "<div>", "{{ end }}", "</div>" },
      expected = true,
    },
    { title = "rejects plain lines", input = { "<div>", "plain text", "</div>" }, expected = false },
    { title = "rejects markers in the middle of a line", input = { "<h1>{{ .Title }}</h1>" }, expected = false },
    { title = "rejects a line starting with }}", input = { "}} text" }, expected = false },
    { title = "rejects a line ending with {{", input = { "text {{" }, expected = false },
    { title = "rejects an empty buffer", input = {}, expected = false },
  }

  it_each(cases, function(case)
    F.lines = function()
      return case.input
    end

    local actual = hasGoTemplateSyntax()

    assert.are.equal(case.expected, actual)
  end)
end)
