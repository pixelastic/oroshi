-- castCollection: Cast a value to a collection if not already one
return function(input)
  if F.isCollection(input) then
    return input
  end
  return { input }
end
