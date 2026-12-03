# music-library

Music library tools on OHT-LAB, deployed via Komodo.

- Mode: Docker Compose, single instance
- Target: docker4
- Services: `lidarr` (port `8686`), `slskd` (port `5030`), `explo`
  (port `7288`), `beets` (CLI only)
- Reverse proxy: Caddy, LAN only
- Storage: app data on node-local storage; the music library and the
  download area come from Komodo variables.

Secrets are Komodo secrets. App data holds SQLite databases, keep it off
CephFS.
