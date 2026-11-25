# Network

The helpers that answer one question about the network of this machine. Each
`network-*` helper prints one value.

## Language

**Online**:

The machine got a real HTTP answer from the **Test URL**. A link alone does not
count: a Wi-Fi connection with no internet is not **Online**. Examples:
`network-is-online`, `network-wait-online`

_Avoid_: connected, up, reachable, has network

**Test URL**:

The endpoint that `network-is-online` requests to decide if the machine is
**Online**. It defaults to the Google 204 connectivity endpoint. The
`NETWORK_TEST_URL` environment variable overrides it. Examples:
`network-is-online`

_Avoid_: ping target, probe, health URL, endpoint

**Interface**:

The name of the active Wi-Fi interface, such as `wlp0s20f3`. It differs from
machine to machine, so no helper hardcodes it. Examples: `network-interface`,
`network-ip`

_Avoid_: device, adapter, card, NIC, iface

**Signal**:

The Wi-Fi strength of the active network, from 0 to 100. It matches the quality
shown by the top bar icon. It carries no bars. Examples: `network-quality`

_Avoid_: quality, strength, bars, RSSI, dBm

**Ping**:

The average round-trip time to a host, in whole milliseconds. It comes from a
foreground run of five packets and is never cached. Examples: `network-ping`

_Avoid_: latency, delay, lag, response time

## Relationships

- The machine is **Online** only if it got an HTTP answer from the **Test URL**
- A link with no internet is not **Online**
- A suspended machine is not **Online**, and it takes a few seconds after a wake
  to be **Online** again
- The **Interface** exists only when the machine is on Wi-Fi
- The **Signal** belongs to the **Interface**

## Flagged ambiguities

- "connected" means a link to an access point. It says nothing about the
  internet. Use **Online** for "the internet answers".
- "quality" is the helper name (`network-quality`), and **Signal** is the term
  for the value it prints.
