-- sortBy: Sort a collection by a specific key or callback
return function(collection, callback)
  -- If a string, return the key by that name
  if F.isString(callback) then
    local key = callback
    callback = function(item)
      return item[key]
    end
  end

  local result = F.clone(collection)
  table.sort(result, function(a, b)
    return callback(a) < callback(b)
  end)
  return result
end
