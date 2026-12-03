# Feishin

[Feishin](https://github.com/jeffvli/feishin) web music player, pinned to the
OHT-LAB Navidrome server. Deployed on OHT-LAB via Komodo.

## Deployment model

- Mode: Docker Compose, single instance
- Target: docker1
- Image: `ghcr.io/jeffvli/feishin`, pinned by `FEISHIN_IMAGE_TAG`
- Reverse proxy: Caddy
- Public hostname: `player.betlem.cloud`
- Host port: `9180`
- Storage: none. Settings and the session live in the browser.

The server is locked (`SERVER_LOCK=true`), so users sign in with their
Navidrome account only. The desktop app is an alternative to the web UI.
