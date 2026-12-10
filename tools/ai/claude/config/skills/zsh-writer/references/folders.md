# Runtime folders: STATE vs CACHE

Write persistent runtime data to `$OROSHI_FOLDER_STATE`, and throw-away data to
`$OROSHI_FOLDER_CACHE`. Default to `STATE`.

An install script that clones or downloads software picks `opt` (executed or
sourced) or `clone` (only read). See
[`tools/basics/directories/README.md`](../../../../../../basics/directories/README.md#opt-or-clone).

See the table and the rules in
[`tools/basics/directories/README.md`](../../../../../../basics/directories/README.md#state-and-cache).
