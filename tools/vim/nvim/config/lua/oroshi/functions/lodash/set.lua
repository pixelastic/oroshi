-- set: Set the value of a given key in a collection
return function(collection, path, value)
  local keys = F.split(path, ".")

  -- Create the objects up to the last key if needed
  local current = collection or {}
  for i = 1, #keys - 1 do
    local key = keys[i]
    if not current[key] then
      current[key] = {}
    end
    current = current[key]
  end

  current[F.last(keys)] = value
end
