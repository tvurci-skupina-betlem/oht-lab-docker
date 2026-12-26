# media-automation

Media library tools on OHT-LAB, deployed via Komodo.

- Mode: Docker Compose, single instance
- Target: docker4
- Services: `prowlarr` (`9696`), `sonarr` (`8989`), `radarr` (`7878`),
  `bazarr` (`6767`), `unpackerr` (no port)
- Reverse proxy: Caddy, LAN only
- Storage: app data on node-local storage; the data root comes from
  Komodo variables.
- Secrets: `SONARR_API_KEY` and `RADARR_API_KEY` in Komodo, 32 hex
  characters each.
