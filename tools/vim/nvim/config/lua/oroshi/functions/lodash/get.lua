-- get: Return the value at the given path in the collection
return function(collection, path, defaultValue)
  local keys = F.split(path, ".")

  local current = collection or {}
  for _, key in ipairs(keys) do
    if current[key] == nil then
      return defaultValue
    end
    current = current[key]
  end

  return current
end
