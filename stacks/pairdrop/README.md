# PairDrop

Personal LocalSend-style file drop in the browser
([PairDrop](https://github.com/schlagmichdoch/PairDrop)), deployed on OHT-LAB
via Komodo.

## Deployment model

- Mode: Docker Compose
- Target: docker3
- Public hostname: `drop.hlav.ac`, behind Cloudflare Access
- Path: Cloudflare Tunnel → Caddy (`192.168.50.115`) → `192.168.50.203:3030`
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
IP survives Cloudflare → Caddy without extra config. Check with
`PAIRDROP_DEBUG_MODE=true` and the container log if devices from different
networks ever see each other.

Access is limited by Cloudflare Access on `drop.hlav.ac`: behind CGNAT,
strangers can share your public IP.

## Upgrades

Bump `PAIRDROP_VERSION` in `komodo/resources/stacks.compose.toml`, run the
resource sync and redeploy.
