return {
  -- append: Add an element at the end of a table
  append = function(container, item)
    table.insert(container, item)
  end,

  -- prepend: Add an element at the beginning of a table
  prepend = function(container, item)
    table.insert(container, 1, item)
  end,

  -- concat: Concatenate multiple tables together
  concat = function(...)
    local ret = {}
    for _, tbl in ipairs({ ... }) do
      for i = 1, #tbl do
        ret[#ret + 1] = tbl[i]
      end
    end
    return ret
  end,

  -- compact: Remove falsy values (nil, false) from array
  compact = function(collection)
    local result = {}
    F.each(collection, function(value)
      if value then
        F.append(result, value)
      end
    end)
    return result
  end,

  -- difference: Returns elements of reference that are not in comparison
  difference = function(reference, comparison)
    -- Build a lookup table for faster checks
    local lookup = {}
    F.each(comparison, function(value)
      lookup[value] = true
    end)

    local result = {}
    F.each(reference, function(value)
      if not lookup[value] then
        F.append(result, value)
      end
    end)

    return result
  end,

  -- each: Run callback on each element of the collection
  each = function(collection, callback)
    for key, value in pairs(collection) do
      local result = callback(value, key, collection)
      -- Stop if explicitly returned false, for early exit
      if result == false then
        break
      end
    end
  end,

  -- filter: Filter a collection based on a callback
  filter = function(collection, callback)
    local filteredList = {}
    F.each(collection, function(value)
      if callback(value) then
        F.append(filteredList, value)
      end
    end)
    return filteredList
  end,

  -- find: Returns the first element that matches the callback predicate
  find = function(collection, callback)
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
  end,

  -- first: Returns the first element of a collection
  first = function(collection)
    return collection[1]
  end,

  -- flatten: Flatten one level deep (like lodash flatten)
  flatten = function(collection)
    local result = {}
    F.each(collection, function(value)
      if not F.isCollection(value) then
        F.append(result, value)
        return
      end

      result = F.concat(result, value)
    end)
    return result
  end,

  -- includes: Check if a given value exists in a table or string
  includes = function(input, value)
    -- String
    if F.isString(input) then
      return string.find(input, value, 1, true) ~= nil
    end
    -- Collection
    return vim.tbl_contains(input, value)
  end,

  -- join: Join a collection with a delimiter
  join = function(collection, delimiter)
    return table.concat(collection, delimiter or ", ")
  end,

  -- last: Returns the last element of a collection
  last = function(collection)
    return collection[#collection]
  end,

  -- length: Returns the length of the string or collection
  -- Note: {"a", "b", "c"} has length 4 (index of last element)
  length = function(input)
    if F.isString(input) then
      return #input
    end

    if F.isCollection(input) then
      return vim.tbl_count(input)
    end

    return 0
  end,

  -- map: Creates an table of values by running each element thru callback
  map = function(collection, callback)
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
  end,

  -- slice: Return part of a collection
  -- Note: 0-indexed, userFinish excluding, accepts negative indices
  slice = function(collection, userStart, userFinish)
    local length = #collection
    local start = userStart or 0
    local finish = userFinish or length

    -- Handle negative indices (count from end)
    if start < 0 then
      start = length + start
    end
    if finish < 0 then
      finish = length + finish
    end

    -- Clamp to array bounds
    start = math.max(0, math.min(start, length))
    finish = math.max(0, math.min(finish, length))

    -- If start >= finish, return empty array
    if start >= finish then
      return {}
    end

    local result = {}
    for i = start + 1, finish do
      F.append(result, collection[i])
    end
    return result
  end,

  -- some: Check if predicate returns truthy for any element of collection
  -- Iteration stops once predicate returns truthy
  some = function(collection, callback)
    return F.find(collection, callback) ~= nil
  end,

  -- sort: Return a sorted version of a collection
  sort = function(collection)
    local result = F.clone(collection)
    table.sort(result)
    return result
  end,

  -- sortBy: Sort a collection by a specific key or callback
  sortBy = function(collection, callback)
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
  end,

  -- uniq: Return unique values from array (removes duplicates)
  uniq = function(collection)
    local seen = {}
    local result = {}
    F.each(collection, function(value)
      if seen[value] then
        return
      end
      seen[value] = true
      F.append(result, value)
    end)
    return result
  end,
}
