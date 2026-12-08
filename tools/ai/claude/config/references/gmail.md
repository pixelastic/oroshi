# Gmail helpers

Use these helpers instead of the Google MCP server.

- `gmail-attachment-add`: Add files to a Draft, and print its draftId, threadId,
  url and attachments as JSON
- `gmail-attachment-download`: Download one attachment of a Message, and print
  the path of the saved file
- `gmail-attachment-remove`: Remove one attachment of a Draft, and print its
  draftId, threadId, url and attachments as JSON
- `gmail-cc-add`: Add addresses to the Cc of a Draft, and print its draftId,
  threadId, url and cc as JSON
- `gmail-cc-remove`: Remove addresses from the Cc of a Draft, or all of them
  with `--all`, and print its draftId, threadId, url and cc as JSON
- `gmail-draft-create`: Create a draft in Gmail, and print its draftId, threadId
  and url as JSON
- `gmail-draft-delete`: Delete a Draft for good, and print its draftId as JSON
- `gmail-draft-read`: Read a Draft, and print it as JSON, with its attachments
- `gmail-draft-update`: Update the core of a Draft, and print its draftId,
  threadId, url and attachments as JSON
- `gmail-label-attach`: Attach a user label to a Thread, and print its threadId
  and name as JSON
- `gmail-label-create`: Create a user label, and print its labelId and name as
  JSON
- `gmail-label-delete`: Delete a user label by name, and print its labelId as
  JSON
- `gmail-label-detach`: Detach a user label from a Thread, and print its
  threadId and name as JSON
- `gmail-label-list`: List the user labels of the Account as a colored table,
  one row per label
- `gmail-label-list-raw`: List the user labels of the Account, one per line, for
  machine consumption
- `gmail-thread-archive`: Remove a Thread from the Inbox, and print its threadId
  as JSON
- `gmail-thread-list`: List the Threads of the inbox as a colored table, one row
  per Thread
- `gmail-thread-list-raw`: List the Threads of the inbox, one per line, for
  machine consumption
- `gmail-thread-read`: Read a Thread as a whole, and print it as a JSON
  envelope, with its Messages oldest first
- `gmail-thread-search`: Search the Threads with a native Gmail query, and print
  them as JSON
- `gmail-thread-trash`: Move a Thread to the trash, and print its threadId as
  JSON
- `gmail-thread-unarchive`: Put a Thread back in the Inbox, and print its
  threadId as JSON
- `gmail-thread-unsubscribe`: Unsubscribe from the mailing list of a Thread, and
  print its threadId, url and done as JSON
- `gmail-thread-untrash`: Restore a Thread from the trash, and print its
  threadId as JSON
- `gmail-thread-update`: Update the state of a Thread, and print its threadId
  and unread as JSON

If unsure about flags, run `<helper> --help`.
