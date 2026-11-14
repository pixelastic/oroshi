-- find: Returns the first element that matches the callback predicate
return function(collection, callback)
  local result = nil
  F.each(collection, function(value, key)
    local check = callback(value, key, collection)
    -- Continue if not found
    if not check then
      return
    end

    result = value
    return false
  end)
  return result
end
