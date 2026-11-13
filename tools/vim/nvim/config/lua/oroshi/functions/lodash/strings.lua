return {
  -- endsWith: Check if string ends with a specific substring
  endsWith = function(input, prefix)
    return string.find(input, prefix, -#prefix, true) == #input - #prefix + 1
  end,

  -- escapeRegExp: Escape special regex characters in a string
  escapeRegExp = function(input)
    return input:gsub("([%^%$%(%)%%%.%[%]%*%+%-%?])", "%%%1")
  end,

  -- replace: Replace all occurrences of a string with another
  replace = function(input, from, to, n)
    return string.gsub(input, from, to, n)
  end,

  -- split: Split a string on a delimiter
  split = function(input, delimiter)
    return vim.split(input, delimiter, { plain = true })
  end,

  -- startsWith: Check if string starts with a specific substring
  startsWith = function(input, prefix)
    return string.find(input, prefix, 1, true) == 1
  end,

  -- substring: Extract a portion of a string between two indices
  substring = function(input, userStart, userEnd)
    local maxLength = #input
    local startIndex = userStart or 0
    local endIndex = userEnd or maxLength

    -- If negative index passed, we only take the last chars
    if startIndex < 0 then
      startIndex = maxLength + startIndex
    end
    if endIndex < 0 then
      endIndex = maxLength + endIndex
    end

    -- Swap if end is before start
    if startIndex > endIndex then
      startIndex, endIndex = endIndex, startIndex
    end

    return string.sub(input, startIndex + 1, endIndex)
  end,

  -- trim: Remove starting/trailing characters
  trim = function(input, characters)
    if not characters then
      characters = "%s" -- Default to whitespace
    end
    return F.replace(input, "^" .. characters .. "*(.-)" .. characters .. "*$", "%1")
  end,
}
