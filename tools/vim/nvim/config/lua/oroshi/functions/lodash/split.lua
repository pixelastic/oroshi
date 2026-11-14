-- split: Split a string on a delimiter
return function(input, delimiter)
  return vim.split(input, delimiter, { plain = true })
end
