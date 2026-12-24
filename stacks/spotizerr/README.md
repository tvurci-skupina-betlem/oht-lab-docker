# Spotizerr

[Spotizerr Phoenix](https://lavaforge.org/spotizerrphoenix/spotizerr-phoenix)
music library tool deployed on OHT-LAB via Komodo.

**Status:** stopped since 2026-12-03, because the account login did not
complete. Replaced by [Mornye](../mornye/README.md). The stack stays in the
repository and in Komodo; `spotizerr.betlem.cloud` returns `502` meanwhile.

## Deployment model

- Mode: Docker Compose, single instance
- Target: docker4
- Services: `spotizerr` (web UI + API), `spotizerr-redis` (task queue)
- Reverse proxy: Caddy
- Hostname: `spotizerr.betlem.cloud`
- Host port: `7171`
- App state: `${SPOTIZERR_DATA_ROOT}` on node-local disk (history is SQLite,
  keep off CephFS)
- Library: `${SPOTIZERR_DOWNLOADS_ROOT}`
- Redis: local named volume (disposable queue state)

The app state holds account credentials, so treat it as sensitive. It must
contain a **file** `.cache` before the first deploy (`touch .cache`),
otherwise Docker creates a directory and the app fails. The container runs as
`PUID`/`PGID` with `SKIP_SET_PERMISSIONS=true`, so ownership must be right on
the host.

## Accounts and login

`ENABLE_AUTH=true`, `DISABLE_REGISTRATION=true`. On first start the app
creates the admin `DEFAULT_ADMIN_USERNAME` with `DEFAULT_ADMIN_PASSWORD`
(Komodo secret `SPOTIZERR_ADMIN_PASSWORD`). Further users are created by the
admin in the UI. Optional Google SSO uses the redirect URI
`<SPOTIZERR_URL>/api/auth/sso/callback` and `SSO_ENABLED=true`.

External accounts are configured in the UI; see the upstream docs.

## Backups

Back up `data/` under the app state (small).
