-- compact: Remove falsy values (nil, false) from array
return function(collection)
  local result = {}
  F.each(collection, function(value)
    if value then
      F.append(result, value)
    end
  end)
  return result
end
