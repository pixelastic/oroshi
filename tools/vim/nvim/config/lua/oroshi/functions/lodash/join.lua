-- join: Join a collection with a delimiter
return function(collection, delimiter)
  return table.concat(collection, delimiter or ", ")
end
