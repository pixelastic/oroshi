# CircleCI helpers

Use these helpers instead of raw `curl` calls on the CircleCI API.

- `circleci-log-read`: Read the log of a CircleCI run, from a URL, a job number
  or a run id, and print it as JSON
- `circleci-project-list`: List the CircleCI projects that the account follows
  as a colored table, one row per project
- `circleci-project-list-raw`: List the CircleCI projects that the account
  follows, one per line, for machine consumption
- `circleci-project-read`: Read a CircleCI project by its slug, and print it as
  JSON
- `circleci-project-search`: Search the CircleCI projects that the account
  follows, and print them as JSON
- `circleci-run-list`: List the runs of a CircleCI project as a colored table,
  one row per run
- `circleci-run-list-raw`: List the runs of a CircleCI project, newest first,
  one per line, for machine consumption
- `circleci-run-read`: Read a CircleCI run by its id, with its jobs, and print
  it as JSON
- `circleci-run-rerun`: Rerun every job of a CircleCI run by its id, and print
  the new run as JSON
- `circleci-run-search`: Search the runs of a CircleCI project, newest first,
  and print them as JSON
- `circleci-run-trigger`: Trigger a new pipeline on a CircleCI project, and
  print it as JSON

If unsure about flags, run `<helper> --help`.
