# SoulSync

[SoulSync](https://github.com/Nezreka/SoulSync) music library management
(playlist sync, tagging, library organisation). Deployed on OHT-LAB via
Komodo.

## Deployment model

- Mode: Docker Compose, single instance
- Target: docker2
- Image: `boulderbadgedad/soulsync`, pinned by `SOULSYNC_IMAGE_TAG`
- Reverse proxy: Caddy
- Hostname: `soulsync.betlem.cloud` (private, local DNS only)
- Host port: `8008`
- App state: `${SOULSYNC_DATA_ROOT}` on node-local disk (SQLite, keep off
  CephFS)
- Library: `${SOULSYNC_MEDIA_ROOT}` on CephFS
- Resource limit: 2 CPU / 2 GiB (upstream default)

`config/` under the app state holds account credentials and API keys, so
treat it as sensitive. The entrypoint starts as root, remaps its user to
`PUID`/`PGID` and drops privileges.

## First run and login

SoulSync has no env-based admin bootstrap: open the UI and finish the setup
wizard. **Do this before the hostname is reachable from outside the LAN.**
External accounts are configured in the UI; nothing goes into Komodo.

## Backups

Back up the `config/` and `data/` directories of the app state (stop the
container or copy the SQLite files with `sqlite3 .backup`).

## Upgrades

Releases are frequent. Bump `SOULSYNC_IMAGE_TAG` in Komodo after checking the
[release notes](https://github.com/Nezreka/SoulSync/releases). Startup can run
DB migrations, so do not restart the container mid-upgrade.

## Validation

```sh
docker compose --env-file .env.example -f compose.yml config
```
