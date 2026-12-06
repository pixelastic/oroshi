# Bluesky helpers

Use these helpers instead of raw `curl` calls on the Bluesky API.

- `bluesky-login`: Log in to Bluesky, and save the OAuth session
- `bluesky-post-create`: Publish a post on Bluesky with its facets and up to
  four images, and print its URI and URL
- `bluesky-post-delete`: Delete one of my Bluesky posts by its AT URI or
  bsky.app URL, and print the deleted post as JSON
- `bluesky-post-lint`: Lint a Draft, without any network call. Publishes nothing
- `bluesky-post-list`: List my Bluesky posts as a colored table, newest first,
  one row per post
- `bluesky-post-list-raw`: List my Bluesky posts, newest first, one per line,
  for machine consumption
- `bluesky-post-read`: Read one Bluesky post by its AT URI or bsky.app URL, and
  print it as JSON
- `bluesky-writer-start`: Initialize a bluesky-writer session and output JSON
  with the draft filepath
- `bluesky-writer-tick`: Copy a bluesky-writer draft file to clipboard

If unsure about flags, run `<helper> --help`.
