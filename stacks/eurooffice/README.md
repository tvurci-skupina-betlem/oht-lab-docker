# Euro-Office Document Server

Online editor for documents, spreadsheets, presentations and PDFs (the
Euro-Office fork of ONLYOFFICE) for the Š&P Outdoor Nextcloud at
`https://sapoutdoor.cloud`. Nextcloud connects to it through its
`eurooffice` app ("Nextcloud Office").

## Deployment model

- Mode: Docker Compose
- Target: docker2
- Reverse proxy: Caddy (`office.sapoutdoor.cloud` → `192.168.50.202:8091`)
- Public hostname: `office.sapoutdoor.cloud` (Cloudflare Tunnel; split DNS in
  the LAN)
- Host port: `8091` on `192.168.50.202` (container port `80`)
- Persistent data: `${EUROOFFICE_DATA_ROOT}` on docker2
  (`/opt/appdata/eurooffice`): `lib/` (cache, fonts), `private/` (generated
  runtime secrets), `logs/`
- One-shot service `log-dirs` creates `logs/{adminpanel,converter,docservice,metrics}`
  before the server starts. Without them supervisord exits and the container
  restarts forever (image v9.3.8).

The image bundles its own PostgreSQL, RabbitMQ and Redis. Open documents live
in Nextcloud; the server only holds editing sessions, so nothing here needs a
backup.

## Secrets

`EUROOFFICE_JWT_SECRET` is a Komodo secret (`openssl rand -hex 32`). The same
value goes into Nextcloud: Administration settings → Nextcloud Office →
Secret key, or `occ config:app:set eurooffice jwt_secret --value ...`.

## Network paths

All three must work, or edits are not saved:

| From | To | URL |
| --- | --- | --- |
| Browser | Document Server | `https://office.sapoutdoor.cloud` |
| Nextcloud (CT 150) | Document Server | `https://office.sapoutdoor.cloud` |
| Document Server | Nextcloud | `https://sapoutdoor.cloud` |

In the LAN both names resolve to Caddy (`192.168.50.115`), a private address,
hence `ALLOW_PRIVATE_IP_ADDRESS=true`.

## Health

```bash
curl -s http://192.168.50.202:8091/healthcheck   # true
```

## Upgrades

Change `EUROOFFICE_VERSION` in `komodo/resources/stacks.compose.toml` to a
release tag from
<https://github.com/Euro-Office/DocumentServer/releases> (image tags carry the
`v` prefix), merge, sync and redeploy. Upgrade outside working hours: open
editing sessions are dropped.
