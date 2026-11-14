-- each: Run callback on each element of the collection
return function(collection, callback)
  for key, value in pairs(collection) do
    local result = callback(value, key, collection)
    -- Stop if explicitly returned false, for early exit
    if result == false then
      break
    end
  end
end
