-- F.clone is defined here, so it cannot call itself
local deepcopy = vim.deepcopy

-- clone: Copy the collection to a new one
return function(collection)
  return deepcopy(collection)
end
