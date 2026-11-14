-- difference: Returns elements of reference that are not in comparison
return function(reference, comparison)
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
end
