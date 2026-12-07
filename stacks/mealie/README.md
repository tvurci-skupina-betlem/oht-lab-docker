# Mealie

Self-hosted recipe manager and meal planner ("kuchařka") deployed on OHT-LAB
via Komodo.

## Deployment model

- Mode: Docker Compose
- Target: docker2
- Reverse proxy: Caddy
- Public hostname: `kucharka.betlem.cloud`
- Host port: `9925` on `192.168.50.202` (container port `9000`)
- Persistent data: `${MEALIE_DATA_ROOT}` on docker2 (`/opt/appdata/mealie`)
  - `mealie.db`: SQLite database
  - `recipes/`, `users/`: images and assets
  - `backups/`: backups made from the Mealie admin UI

## Storage

State lives on docker2's local disk, outside the Komodo Git checkout. The
checkout can be deleted and cloned again at any time. SQLite is why it is not
on CephFS.

Back up `/opt/appdata/mealie` with Mealie stopped, or create a backup in
Mealie (Admin → Backups), which writes a zip to `backups/`.

## First boot

Open `https://kucharka.betlem.cloud` and sign in with the default admin
`changeme@example.com` / `MyPassword`. Change the e-mail and password right
away: the site is public. Public sign-up is off (`ALLOW_SIGNUP=false`); invite
other users from the UI.

## Optional: OpenAI

Set the Komodo secret behind `MEALIE_OPENAI_API_KEY` to enable importing
recipes from images and AI ingredient parsing. Recipe text is then sent to
OpenAI. Empty by default.

## Upgrades

Bump `MEALIE_VERSION` in `komodo/resources/stacks.compose.toml`. Read the
release notes first and take a Mealie backup before major versions.
