return {
  -- castCollection: Cast a value to a collection if not already one
  castCollection = function(input)
    if F.isCollection(input) then
      return input
    end
    return { input }
  end,

  -- isCollection: Check if variable is a collection
  isCollection = function(input)
    return type(input) == "table"
  end,

  -- isEmpty: Check if the collection is empty
  isEmpty = function(collection)
    return #collection == 0
  end,

  -- isFunction: Check if variable is a function
  isFunction = function(input)
    return type(input) == "function"
  end,

  -- isNumber: Check if variable is a number
  isNumber = function(input)
    return type(input) == "number"
  end,

  -- isString: Check if variable is a string
  isString = function(input)
    return type(input) == "string"
  end,
}
