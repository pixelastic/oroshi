-- escapeRegExp: Escape special regex characters in a string
return function(input)
  return input:gsub("([%^%$%(%)%%%.%[%]%*%+%-%?])", "%%%1")
end
