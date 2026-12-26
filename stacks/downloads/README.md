# downloads

Download client on OHT-LAB, deployed via Komodo.

- Mode: Docker Compose, single instance
- Target: docker4
- Services: `gluetun` (VPN client), `qbittorrent` (web UI port `8080`, peer
  port `26008` through the VPN only)
- Reverse proxy: Caddy, LAN only
- Storage: app data on node-local storage; the data root comes from
  Komodo variables.

Komodo secrets, from the provider's WireGuard config:

- `DOWNLOADS_WIREGUARD_PRIVATE_KEY`: `PrivateKey`
- `DOWNLOADS_WIREGUARD_PRESHARED_KEY`: `PresharedKey`
- `DOWNLOADS_WIREGUARD_ADDRESSES`: `Address`, IPv4 part only

The host needs `/dev/net/tun`. `qbittorrent` restarts itself about two minutes
after a `gluetun` restart. If `gluetun` stays stopped longer, start the whole
stack again.

On first start the web UI prints a temporary admin password to the
container log. Set a permanent one in the web UI.
