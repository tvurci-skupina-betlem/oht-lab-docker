# Frigate

[Frigate](https://frigate.video/) NVR with object detection. Deployed on
OHT-LAB via Komodo.

## Deployment model

- Mode: Docker Compose, single instance
- Target: docker1 (CT 201 on pve1), Intel N150 iGPU
- Image: `ghcr.io/blakeblackshear/frigate`, pinned by `FRIGATE_IMAGE_TAG`
- Host ports on `192.168.50.201`: `8971` (UI, with login), `8554` (RTSP
  restream), `8555` tcp/udp (WebRTC). Port `5000` (API without login) is
  not published.
- Hostname: `frigate.betlem.cloud`, public through the Cloudflare Tunnel
  (Caddy → `http://192.168.50.201:8971`). `tls.enabled: false` in
  `config.yml`, because Caddy terminates TLS.

## Storage

- `/config` ← `/opt/appdata/frigate/config` on the CT 201 rootfs (NVMe):
  `config.yml` and `frigate.db`.
- `/media/frigate` ← `/mnt/frigate`. That is pve1 ZFS `hdd/frigate`
  (recordsize 1M, no compression, quota 3T), passed to CT 201 as bind
  mount `mp1` with `backup=0`.
- `/tmp/cache` ← tmpfs, 1 GB of RAM.

Recordings are not snapshotted or replicated. Retention is set in
`config.yml` (`record`, `snapshots`). The ZFS quota keeps Frigate away from
the Š&P Outdoor data on the same pool.

## Detection and decoding

- Detector: OpenVINO on `GPU` (iGPU) with the bundled SSDLite MobileNet v2.
  Inference about 10 ms on the N150.
- Decoding: `preset-vaapi` (iHD driver).
- The iGPU is shared with Jellyfin transcoding on the same node.

## First run

1. Copy `config.example.yml` to `/opt/appdata/frigate/config/config.yml`
   (done on docker1 on 2026-12-03).
2. Deploy the stack. On first start Frigate creates the user `admin` and
   prints the password in the log (`docker logs frigate`). Change it in
   Settings → Users.
3. Add cameras in the UI. Use the camera substream for `detect` and the main
   stream for `record`.
4. Raise `FRIGATE_SHM_SIZE` in Komodo according to the SHM calculator in the
   Frigate docs.
