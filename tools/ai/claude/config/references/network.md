# Network helpers

Use these helpers to inspect the network and wait for connectivity.

- `network-interface`: Print the Interface name of the active Wi-Fi
- `network-ip`: Print the local IPv4 address of the Interface
- `network-is-online`: Check if the machine is online, with a real HTTP request
  to the Test URL
- `network-ping`: Print the average Ping in whole milliseconds (five packets, no
  cache)
- `network-quality`: Print the Signal (0 to 100) of the active Wi-Fi
- `network-ssid`: Print the SSID of the active Wi-Fi
- `network-wait-online`: Wait until the machine is online, polling
  network-is-online every 2 seconds

If unsure about flags, run `<helper> --help`.
