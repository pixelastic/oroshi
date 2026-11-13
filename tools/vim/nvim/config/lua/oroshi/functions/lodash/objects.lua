-- F.clone is defined here, so it cannot call itself
local deepcopy = vim.deepcopy

return {
  -- clone: Copy the collection to a new one
  clone = function(collection)
    return deepcopy(collection)
  end,

  -- get: Return the value at the given path in the collection
  get = function(collection, path, defaultValue)
    local keys = F.split(path, ".")

    local current = collection or {}
    for _, key in ipairs(keys) do
      if current[key] == nil then
        return defaultValue
      end
      current = current[key]
    end

    return current
  end,

  -- merge: Recursively merge tables
  merge = function(one, two)
    return vim.tbl_deep_extend("force", {}, one or {}, two or {})
  end,

  -- pick: Return a collection with only the specified keys
  pick = function(collection, keys)
    local result = {}
    F.each(keys, function(key)
      if collection[key] ~= nil then
        result[key] = collection[key]
      end
    end)
    return result
  end,

  -- set: Set the value of a given key in a collection
  set = function(collection, path, value)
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
  end,
}
