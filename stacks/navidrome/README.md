# Navidrome

[Navidrome](https://www.navidrome.org/) music server with a web player and
the Subsonic API for mobile apps. Deployed on OHT-LAB via Komodo.

## Deployment model

- Mode: Docker Compose, single instance
- Target: docker4
- Image: `deluan/navidrome`, pinned by `NAVIDROME_IMAGE_TAG`
- Reverse proxy: Caddy
- Public hostname: `music.betlem.cloud`
- Host port: `4533`
- Storage: app data and the music library on node-local storage. Paths come
  from the Komodo variables `MEDIA_APPDATA_ROOT` and `MEDIA_MUSIC_ROOT`.
  The library is mounted read-only.

App data holds the SQLite database (users, playlists, ratings), so keep it
off CephFS and include it in backups.

## First run and login

The **first user who opens the UI becomes admin**. Create it right after the
first deploy, before the public hostname exists. Further users are created
by the admin under Settings → Users.

The library is rescanned every `NAVIDROME_SCAN_SCHEDULE` (1 h by default).

## Mobile apps

Any Subsonic/OpenSubsonic client works (Symfonium, Tempo, Ultrasonic, DSub)
with server `https://music.betlem.cloud` and the Navidrome account.
