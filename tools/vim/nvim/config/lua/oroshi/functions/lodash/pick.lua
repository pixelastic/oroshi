-- pick: Return a collection with only the specified keys
return function(collection, keys)
  local result = {}
  F.each(keys, function(key)
    if collection[key] ~= nil then
      result[key] = collection[key]
    end
  end)
  return result
end
