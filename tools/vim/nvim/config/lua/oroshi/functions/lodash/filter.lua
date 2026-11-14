-- filter: Filter a collection based on a callback
return function(collection, callback)
  local filteredList = {}
  F.each(collection, function(value)
    if callback(value) then
      F.append(filteredList, value)
    end
  end)
  return filteredList
end
