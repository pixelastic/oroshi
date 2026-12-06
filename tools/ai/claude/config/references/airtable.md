# Airtable helpers

Use these helpers instead of raw `curl` calls on the Airtable API.

- `airtable-attachment-add`: Upload a local file into a Field of type
  Attachment, and print the Record as JSON
- `airtable-attachment-remove`: Remove Attachments from a Field of type
  Attachment, by ID, and print the Record as JSON
- `airtable-attachment-replace`: Replace every Attachment of a Field with one
  local file, and print the Record as JSON
- `airtable-base-list`: List the Airtable bases the token can access as a
  colored table, one row per base
- `airtable-base-list-raw`: List the Airtable bases the token can access, one
  per line, for machine consumption
- `airtable-record-create`: Create an Airtable record, and print it as JSON
- `airtable-record-delete`: Delete an Airtable record by its ID, and print the
  ID
- `airtable-record-list`: List the Records of an Airtable table as a colored
  table, one row per record
- `airtable-record-list-raw`: List the Records of an Airtable table, one per
  line, for machine consumption
- `airtable-record-read`: Read an Airtable record by its ID, and print it as
  JSON
- `airtable-record-search`: Search the Records of an Airtable table with a
  formula, and print them as JSON
- `airtable-record-update`: Update some fields of an Airtable record, and print
  it as JSON
- `airtable-table-list`: List the tables of an Airtable base as a colored table,
  one row per table
- `airtable-table-list-raw`: List the tables of an Airtable base, one per line,
  for machine consumption

If unsure about flags, run `<helper> --help`.
