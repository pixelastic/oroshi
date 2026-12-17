Produce a JSON document that follows these rules.

The objects of the array are sorted by `slug`, in alphabetical order.

Each object has three keys:

- `title`: a short title in English, like a recipe name
- `slug`: the `title` in camelCase, with a lowercase first letter. For example,
  the title "Red Apple Pie" gives the slug `redApplePie`
- `tags`: an array of tags. Each tag is one of `apple`, `pear`, `cherry`,
  `apricot` or `plum`

The array holds between 3 and 5 objects.

The document has a top-level key `data`, which holds the array, and a top-level
key `_name`. The value of `_name` is a string that holds a UUID, like
`3f2b8c1e-5a4d-4e7b-9c6a-1d2e3f4a5b6c`.

Answer with the JSON document only. Do not add any text before or after it.
