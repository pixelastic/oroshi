-- removePrefix: Remove a leading prefix from a string, matching plain text
return function(input, prefix)
  if not F.startsWith(input, prefix) then
    return input
  end

  return string.sub(input, #prefix + 1)
end
