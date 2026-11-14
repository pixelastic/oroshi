-- sort: Return a sorted version of a collection
return function(collection)
  local result = F.clone(collection)
  table.sort(result)
  return result
end
