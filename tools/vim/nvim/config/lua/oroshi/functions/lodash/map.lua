-- map: Creates an table of values by running each element thru callback
return function(collection, callback)
  -- Usage:
  -- _.map(collection, 'key')          -- Return table of all keys
  -- _.map(collection, function() end) -- apply function to all items

  -- If a string, return the key by that name
  if F.isString(callback) then
    local key = callback
    callback = function(item, _)
      return item[key]
    end
  end

  local ret = {}
  F.each(collection, function(value, key)
    F.append(ret, callback(value, key))
  end)
  return ret
end
