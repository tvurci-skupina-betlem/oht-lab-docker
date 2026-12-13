# downloads

Download client on OHT-LAB, deployed via Komodo.

- Mode: Docker Compose, single instance
- Target: docker4
- Services: `qbittorrent` (web UI port `8080`, peer port `4407`)
- Reverse proxy: Caddy, LAN only
- Storage: app data on node-local storage; the data root comes from
  Komodo variables.

On first start the web UI prints a temporary admin password to the
container log. Set a permanent one in the web UI.
