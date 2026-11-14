-- concat: Concatenate multiple tables together
return function(...)
  local ret = {}
  for _, tbl in ipairs({ ... }) do
    for i = 1, #tbl do
      ret[#ret + 1] = tbl[i]
    end
  end
  return ret
end
