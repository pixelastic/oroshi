# Google Calendar helpers

Use these helpers instead of the Google MCP server.

- `gcal-attendee-add`: Invite people to an Event, and print it as JSON
- `gcal-attendee-remove`: Uninvite one person from an Event, and print it as
  JSON
- `gcal-calendar-list`: List the Calendars of the Account as a colored table,
  one row per Calendar
- `gcal-calendar-list-raw`: List the Calendars of the Account, one per line, for
  machine consumption
- `gcal-event-accept`: Accept an Event: Self confirms that they will attend
- `gcal-event-create`: Create an Event, and print it as JSON
- `gcal-event-decline`: Decline an Event: Self confirms that they will be absent
- `gcal-event-delete`: Delete an Event, and print its eventId
- `gcal-event-list`: List the Events of a period as a colored table, one row per
  Event
- `gcal-event-list-raw`: List the Events of a period, one per line, for machine
  consumption
- `gcal-event-read`: Read one Event, and print it as JSON
- `gcal-event-search`: Search the Events of a Calendar with a free text, one per
  line, for machine consumption
- `gcal-event-tentative`: Mark an Event as tentative: Self hopes to attend, but
  cannot confirm yet
- `gcal-event-update`: Update an Event, and print it as JSON

If unsure about flags, run `<helper> --help`.
