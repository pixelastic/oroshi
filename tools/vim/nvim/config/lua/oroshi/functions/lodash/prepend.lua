-- prepend: Add an element at the beginning of a table
return function(container, item)
  table.insert(container, 1, item)
end
