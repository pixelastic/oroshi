-- trim: Remove starting/trailing characters
return function(input, characters)
  if not characters then
    characters = "%s" -- Default to whitespace
  end
  return F.replace(input, "^" .. characters .. "*(.-)" .. characters .. "*$", "%1")
end
