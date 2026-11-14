-- some: Check if predicate returns truthy for any element of collection
-- Iteration stops once predicate returns truthy
return function(collection, callback)
  return F.find(collection, callback) ~= nil
end
