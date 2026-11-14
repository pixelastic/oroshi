-- length: Returns the length of the string or collection
-- Note: {"a", "b", "c"} has length 4 (index of last element)
return function(input)
  if F.isString(input) then
    return #input
  end

  if F.isCollection(input) then
    return vim.tbl_count(input)
  end

  return 0
end
