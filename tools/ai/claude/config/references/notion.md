# Notion helpers

Use these helpers instead of raw `curl` calls on the Notion API.

- `notion-database-create`: Create a Notion database under a parent page, and
  print it as JSON
- `notion-database-delete`: Put a Notion database in the trash by its ID or URL,
  and print the ID
- `notion-database-list`: List the rows of a Notion database as a colored table,
  one line per row
- `notion-database-list-raw`: List the rows of a Notion database, one per line
- `notion-database-read`: Read a Notion database by its ID or URL, and print it
  as JSON
- `notion-database-search`: Search the titles of the Notion workspace for
  databases, and print them as JSON
- `notion-database-update`: Update the title and the properties of a Notion
  database, and print it as JSON
- `notion-icon-generate`: Set the icon of a Notion page from the first image it
  holds, and print one result per page
- `notion-icon-read`: Read the icon of a Notion page, and print it
- `notion-icon-update`: Set the icon of a Notion page, and print it
- `notion-page-append`: Add some content at the end of a Notion page, and print
  it as JSON
- `notion-page-create`: Create a Notion page under a parent, and print it as
  JSON
- `notion-page-delete`: Put a Notion page in the trash by its ID or URL, and
  print the ID
- `notion-page-list`: List the sub-pages of a Notion page as a colored table,
  one row per page
- `notion-page-list-raw`: List the sub-pages of a Notion page, one per line
- `notion-page-read`: Read a Notion page by its ID or URL, and print it as JSON
- `notion-page-remove`: Delete one passage of a Notion page, and print the page
  as JSON
- `notion-page-replace`: Swap one passage of a Notion page for another, and
  print the page as JSON
- `notion-page-search`: Search the titles of the Notion workspace for pages, and
  print them as JSON
- `notion-page-update`: Update some properties of a Notion page, and print it as
  JSON

If unsure about flags, run `<helper> --help`.
