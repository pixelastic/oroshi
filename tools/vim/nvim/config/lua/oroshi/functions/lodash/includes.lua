-- includes: Check if a given value exists in a table or string
return function(input, value)
  -- String
  if F.isString(input) then
    return string.find(input, value, 1, true) ~= nil
  end
  -- Collection
  return vim.tbl_contains(input, value)
end
