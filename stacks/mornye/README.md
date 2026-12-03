# Mornye

[Mornye](https://github.com/mornyeapp/Mornye-Python) music library tool in
web mode, deployed on OHT-LAB via Komodo.

- Mode: Docker Compose, single instance
- Target: docker4
- Image: `ghcr.io/mornyeapp/mornye-python`, pinned by `MORNYE_IMAGE_TAG`
  (upstream publishes only `latest` and `sha-*` tags)
- Reverse proxy: Caddy, LAN only
- Host port: `8085`
- Storage: app data (SQLite, extensions) on node-local storage, output in a
  subfolder of the music library.

The web UI is protected by `MORNYE_WEB_TOKEN` (Komodo secret). Open
`<url>/?token=<token>` once; the browser keeps a cookie afterwards.
