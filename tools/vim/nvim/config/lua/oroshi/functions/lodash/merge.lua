-- merge: Recursively merge tables
return function(one, two)
  return vim.tbl_deep_extend("force", {}, one or {}, two or {})
end
