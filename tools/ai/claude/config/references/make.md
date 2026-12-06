# Make helpers

Use these helpers instead of raw `curl` calls on the Make API.

- `make-connection-create`: Create a Make OAuth connection, authorize it in the
  browser, and print it as JSON
- `make-connection-delete`: Delete a Make connection by its ID, and print the ID
- `make-connection-list`: List the Connections of the Make team as a colored
  table, one row per Connection
- `make-connection-list-raw`: List the Connections of the Make team, one per
  line, for machine consumption
- `make-connection-read`: Read a Make connection by its ID, and print it as
  JSON, with its scopes
- `make-connection-reauthorize`: Authorize a Make OAuth connection again in the
  browser, and print it as JSON
- `make-connection-rename`: Rename a Make connection, and print it as JSON
- `make-connection-verify`: Tell if a Make connection still works, by its ID:
  prints true or false
- `make-execution-list`: List the Executions of a Make scenario as a colored
  table, one row per execution
- `make-execution-list-raw`: List the Executions of a Make scenario, newest
  first, one per line, for machine consumption
- `make-execution-read`: Read a Make execution by its ID, and print it as JSON
- `make-execution-search`: Search the Executions of a Make scenario, newest
  first, and print them as JSON
- `make-folder-create`: Create a Make folder, and print it as JSON
- `make-folder-delete`: Delete an empty Make folder by its ID, and print the ID
- `make-folder-list`: List the top-level Folders of the Make team as a colored
  table, one row per folder
- `make-folder-list-raw`: List the top-level Folders of the Make team, one per
  line, for machine consumption
- `make-folder-read`: Read a Make folder by its ID, with its direct subfolders
  and scenarios, and print it as JSON
- `make-folder-update`: Rename or move a Make folder, and print it as JSON
- `make-scenario-blueprint`: Read the full blueprint of a Make scenario by its
  ID, and print it as JSON
- `make-scenario-create`: Create a Make scenario, and print it as JSON, with
  isinvalid and its flow
- `make-scenario-delete`: Delete a Make scenario by its ID, and print the ID
- `make-scenario-disable`: Disable a Make scenario by its ID, so it stops
  running, and print it as JSON
- `make-scenario-enable`: Enable a Make scenario by its ID, so it runs on its
  scheduling, and print it as JSON
- `make-scenario-list`: List the Scenarios of the Make team as a colored table,
  one row per scenario
- `make-scenario-list-raw`: List the Scenarios of the Make team, one per line,
  for machine consumption
- `make-scenario-module-list`: List the modules of a Make scenario with their
  operations as a colored table, one row per module
- `make-scenario-module-list-raw`: List the modules of a Make scenario with
  their operations, one per line, for machine consumption
- `make-scenario-read`: Read a Make scenario by its ID, and print it as JSON
- `make-scenario-run`: Run an enabled Make scenario by its ID, and print the
  execution ID
- `make-scenario-search`: Search the Scenarios of the Make team by name, and
  print them as JSON
- `make-scenario-update`: Update some fields of a Make scenario, and print it as
  JSON, with isinvalid and its flow
- `make-webhook-create`: Create a Make webhook in the team, and print it as JSON
- `make-webhook-delete`: Delete a Make webhook by its ID, and print the ID
- `make-webhook-disable`: Disable a Make webhook by its ID, so it stops
  accepting data, and print it as JSON
- `make-webhook-enable`: Enable a Make webhook by its ID, so it accepts data,
  and print it as JSON
- `make-webhook-list`: List the Webhooks of the Make team as a colored table,
  one row per Webhook
- `make-webhook-list-raw`: List the Webhooks of the Make team, one per line, for
  machine consumption
- `make-webhook-read`: Read a Make webhook by its ID or its URL, and print it as
  JSON
- `make-webhook-rename`: Rename a Make webhook, and print it as JSON

If unsure about flags, run `<helper> --help`.
