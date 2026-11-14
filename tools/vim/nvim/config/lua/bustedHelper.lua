-- Loaded by busted before every spec: makes F, O and O_require available
require("oroshi.globals")

-- it_each: Generate one `it` per case, named after case.title
-- Must be called from a describe block
function it_each(cases, callback)
  local busted = require("busted")
  for _, case in ipairs(cases) do
    busted.it(case.title, function()
      callback(case)
    end)
  end
end
