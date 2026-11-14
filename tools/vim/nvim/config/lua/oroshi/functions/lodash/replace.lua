-- replace: Replace all occurrences of a string with another
return function(input, from, to, n)
  return string.gsub(input, from, to, n)
end
