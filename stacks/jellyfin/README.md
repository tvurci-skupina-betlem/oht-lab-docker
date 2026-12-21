# Jellyfin

[Jellyfin](https://jellyfin.org/) media server for films and TV. Deployed on
OHT-LAB via Komodo.

## Deployment model

- Mode: Docker Compose, single instance
- Target: docker1 (CT 201 on pve1). pve1 has a working Intel N150 iGPU;
  pve4 still runs with the iGPU disabled.
- Image: `jellyfin/jellyfin`, pinned by `JELLYFIN_IMAGE_TAG`
- Host port: `8096` on `192.168.50.201`
- Hostname: `jellyfin.betlem.cloud`, public through the Cloudflare Tunnel
  (Caddy → `192.168.50.201:8096`). In the LAN, Technitium sends it straight
  to Caddy.
- Risk accepted on 2026-12-03: Cloudflare's terms do not allow serving
  mostly video through its proxy. If Cloudflare limits the account, move
  Jellyfin to Tailscale or a DNS-only record with a port forward.

## Storage

- `/config` ← `/opt/appdata/jellyfin/config` on the CT 201 rootfs (NVMe,
  `local-lvm`).
- `/cache` ← `/opt/appdata/jellyfin/cache`, same disk, safe to lose.
- `/media` (read-only) ← `/mnt/media/media`. That is pve4 `tank/media`,
  mounted over NFS read-only on pve1 at `/mnt/pve4-media` and passed to
  CT 201 as bind mount `mp2`.

The library is `tank/media/media/{movies,tv,music-videos}` on pve4. When pve4
is down, the NFS mount (`soft`) returns errors and playback fails, while the
rest of docker1 keeps running.

## Hardware acceleration

CT 201 gets `/dev/dri/renderD128` via `dev0: /dev/dri/renderD128,gid=104`.
The container joins GID 104 (`render` in docker1) through `group_add`.

In the UI: Dashboard → Playback → Transcoding:

- Hardware acceleration: Intel QuickSync (QSV)
- Decoding: H264, HEVC, HEVC 10bit, VP9, VP9 10bit, AV1
- Enable low-power H.264 and HEVC encoders: on (GuC/HuC are loaded on pve1)
- Enable HEVC encoding: on

Check from docker1:

```sh
docker exec jellyfin /usr/lib/jellyfin-ffmpeg/vainfo --display drm --device /dev/dri/renderD128
```

## First run

The first-run wizard creates the admin account. Finish it right after the
first deploy. Add libraries with the paths `/media/movies` and `/media/tv`.
