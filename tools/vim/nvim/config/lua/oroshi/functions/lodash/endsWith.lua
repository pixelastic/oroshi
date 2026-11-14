-- endsWith: Check if string ends with a specific substring
return function(input, prefix)
  return string.find(input, prefix, -#prefix, true) == #input - #prefix + 1
end
