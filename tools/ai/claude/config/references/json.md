# JSON helpers

Use these helpers to read and edit JSON, instead of ad hoc `jq` pipelines.

- `json-array`: Convert arguments into a JSON array of strings
- `json-array-add`: Append a string to a JSON array file in-place, creating the
  file if absent
- `json-array-sort`: Sort a JSON array consistently
- `json-count`: Count elements in a JSON array
- `json-filter`: Filter a JSON array to only keep specific elements
- `json-fix`: Fix JSON files via prettier→eslint→prettier chain
- `json-get`: Read a single key from a JSON file or stdin
- `json-head`: Return the top elements of a JSON array file
- `json-is-valid`: Exit 0 if input is valid JSON, exit 1 otherwise
- `json-lint`: Lint JSON files via eslint
- `json-merge`: Merge two or more JSON objects together (shallow,
  left-to-right).
- `json-pretty`: Pretty-print a JSON string
- `json-random`: Return a random element from a JSON array, and save it to
  clipboard
- `json-set`: Write a single key into a JSON file in-place
- `json2yml`: Convert a JSON file into a .yml file. Pass `--stdout` to print the
  YAML instead
- `json2csv`: Convert a JSON file into a .csv file. Pass `--stdout` to print the
  CSV instead
- `jsonc-remove-key`: Remove a top-level key from a JSONC file, preserving
  comments
- `jsonc2json`: Convert a JSONC file to a .json file by stripping // line
  comments. Pass `--stdout` to print the JSON instead
- `jsonl2json`: Convert a .jsonl file to a .json file. Pass `--stdout` to print
  the JSON instead

If unsure about flags, run `<helper> --help`.
