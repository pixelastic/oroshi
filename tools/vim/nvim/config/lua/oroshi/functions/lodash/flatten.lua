-- flatten: Flatten one level deep (like lodash flatten)
return function(collection)
  local result = {}
  F.each(collection, function(value)
    if not F.isCollection(value) then
      F.append(result, value)
      return
    end

    result = F.concat(result, value)
  end)
  return result
end
