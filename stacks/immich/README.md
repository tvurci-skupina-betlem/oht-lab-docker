# Immich

[Immich](https://immich.app/) photo and video library. Deployed on OHT-LAB
via Komodo.

## Deployment model

- Mode: Docker Compose, single instance
- Target: docker1 (CT 201 on pve1), Intel N150 iGPU
- Images: `immich-server`, `immich-machine-learning` (`-openvino`),
  Valkey and the Immich Postgres image. `IMMICH_VERSION` pins the release;
  the Valkey and Postgres digests come from that release's
  `docker-compose.yml`. `IMMICH_ML_VERSION` overrides the tag of the
  machine learning image. Set it only when upstream skips an `-openvino`
  build for a release (as with v3.4.2, immich-app/immich#33470).
- Postgres 19 since v4.0.0. The `-upgrade` image migrated the pg14 data
  directory in place; it can later be swapped for the plain
  `19-vectorchord1.5.0` image.
- Host port: `192.168.50.201:2283`
- Hostname: `immich.betlem.cloud`. In the LAN it resolves to Caddy
  directly (split horizon). From the internet it goes through the
  Cloudflare Tunnel, which limits one request to 100 MB.

## Storage

- `/data` ← `/mnt/immich`. That is pve1 ZFS `hdd/immich` (recordsize 1M,
  zstd, quota 4T), passed to CT 201 as bind mount `mp3` with `backup=0`.
  It holds originals, thumbnails, encoded video and the nightly database
  dumps in `backups/`.
- Postgres ← `/opt/appdata/immich/postgres` on the CT 201 rootfs (NVMe).
- Model cache ← `/opt/appdata/immich/model-cache`.
- Server cache (`/cache`, v4+, re-downloadable) ← `/opt/appdata/immich/cache`.

## Backup

- The database is dumped by Immich every night to `/mnt/immich/backups`
  (Administration → Settings → Backup), so the dump travels with the
  photos.
- `hdd/immich` is snapshotted by sanoid on pve1 and replicated by syncoid
  to `backup/replica/immich`.
- Restore: recreate the stack with an empty database directory, then
  restore the dump as described in the
  [Immich backup docs](https://docs.immich.app/administration/backup-and-restore).

## Hardware acceleration

- Machine learning: OpenVINO on the iGPU (`/dev/dri/renderD128`).
- Transcoding: set Quick Sync in Administration → Settings → Video
  Transcoding → Hardware Acceleration.
- The iGPU is shared with Jellyfin and Frigate on the same node.

## First run

1. Open `https://immich.betlem.cloud` and create the first user. It
   becomes the administrator.
2. Turn on the storage template before the first import.
3. Check that the nightly database backup is enabled.
