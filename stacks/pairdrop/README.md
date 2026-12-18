# PairDrop

Personal LocalSend-style file drop in the browser
([PairDrop](https://github.com/schlagmichdoch/PairDrop)), deployed on OHT-LAB
via Komodo.

## Deployment model

- Mode: Docker Compose
- Target: docker3
- Public hostname: `drop.hlav.ac`, open to anyone (no Cloudflare Access, trial
  since 2026-12-18)
- Path: Cloudflare Tunnel route straight to `192.168.50.203:3030`, no Caddy
  (the Caddy DNS token has no access to the `hlav.ac` zone; TLS ends at
  Cloudflare)
- Stateless: no data volume, nothing is stored on the server

## How transfers flow

1. Browsers meet over a WebSocket to this server (signaling).
2. They try a direct WebRTC connection (STUN: `stun.cloudflare.com`).
   Direct transfers are end-to-end encrypted (DTLS) and never touch the
   server, on the LAN or across the internet.
3. If that fails (CGNAT, symmetric NAT, mobile data) and `WS_FALLBACK=true`,
   files are relayed through this server over the WebSocket. That path is
   **not end-to-end encrypted**: TLS ends at Cloudflare, so Cloudflare and
   this server could read the data. It also uses the home line's upload.

There is no TURN server: OHT-LAB is behind CGNAT, so it can't take inbound
UDP. To make every transfer end-to-end encrypted, run coturn on a VPS, add it
to `rtc_config.json` and set `PAIRDROP_WS_FALLBACK=false`.

## Client IPs

PairDrop shows devices with the same public IP to each other automatically.
It reads `CF-Connecting-IP` first, then `X-Forwarded-For`, so the real client
IP survives the Cloudflare Tunnel without extra config. Check with
`PAIRDROP_DEBUG_MODE=true` and the container log if devices from different
networks ever see each other.

## Open instance

The instance is public. Transfers between our own devices stay private (direct
WebRTC is end-to-end encrypted, nothing is stored), but:

- strangers can relay their transfers through this server via the WebSocket
  fallback, using the home upload and the Cloudflare tunnel;
- behind CGNAT or on mobile data, strangers share our public IP, so they see
  our devices as "local" and can offer files (receiving always needs a click).

If that becomes a problem: set `PAIRDROP_WS_FALLBACK=false` first, then put
Cloudflare Access (Everyone + One-time PIN) in front of `drop.hlav.ac`.

## Upgrades

Bump `PAIRDROP_VERSION` in `komodo/resources/stacks.compose.toml`, run the
resource sync and redeploy.
