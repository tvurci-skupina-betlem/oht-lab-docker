# OdoDash

[OdoDash](https://github.com/moshiur-hridoy/OdoDash) vehicle dashboard
("auta"): fuel and EV charging, expenses, maintenance, tyres, trips,
reminders and documents for the household's vehicles. Deployed on OHT-LAB via
Komodo.

## Deployment model

- Mode: Docker Compose, single instance
- Target: docker2
- Image: `ghcr.io/moshiur-hridoy/ododash`, pinned by `ODODASH_VERSION`
- Reverse proxy: Caddy
- Hostname: `auta.betlem.cloud`. It has no public DNS record as of 2026-12-24,
  so it is reachable only from the LAN and tailnet
- Host port: `5050` on `192.168.50.202`
- Persistent data: `${ODODASH_DATA_ROOT}` on docker2 (`/opt/appdata/ododash`)
  - `may.db`: SQLite database (the app is a fork of May and keeps its names)
  - `uploads/`: receipts and documents
  - `.secret_key`: session key, generated on first start

## Storage

State lives on docker2's local disk, outside the Komodo Git checkout. SQLite
is why it is not on CephFS. Back up `/opt/appdata/ododash` with the stack
stopped. Losing `.secret_key` only logs everyone out.

## First boot

The admin user is `admin`. Its password is generated on the first start and
printed once in the container log (Komodo → stack `ododash` → Log, or
`docker logs ododash` on docker2). Sign in at `https://auta.betlem.cloud` and
change it right away. Further users are created by the
admin; vehicles can be shared between users.

## Optional integrations

E-mail and ntfy/Pushover/webhook reminders, Telegram fuel logging and the
Home Assistant integration are configured in the app settings. None is
needed to run it.

## Upgrades

Bump `ODODASH_VERSION` in `komodo/resources/stacks.compose.toml`. Database
migrations run automatically on start; back up the data path first.
