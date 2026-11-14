-- substring: Extract a portion of a string between two indices
return function(input, userStart, userEnd)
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
end
