-- uniq: Return unique values from array (removes duplicates)
return function(collection)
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
end
