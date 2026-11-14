-- startsWith: Check if string starts with a specific substring
return function(input, prefix)
  return string.find(input, prefix, 1, true) == 1
end
