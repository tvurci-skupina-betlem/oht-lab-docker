# Zigbee2MQTT

Zigbee2MQTT for Betlém. It replaced the Zigbee2MQTT Home Assistant add-on in
HAOS (VM 303 on pve3), so Zigbee can keep working when HAOS is down or being
upgraded. Home Assistant is a normal MQTT client and keeps its entities through
discovery.

**Status:** production since 2026-12-21. The HAOS add-on is stopped, with
**Start on boot** and **Watchdog** off, and is kept only for rollback. Never
start it while this stack runs.

## Placement and availability

- One instance on `docker-ha1`, CT 205, `192.168.50.205`, next to the broker.
- CT rootfs is Ceph RBD and a Proxmox HA resource on pve1-3. A node failure
  restarts the CT elsewhere, with an interruption. This is not a cluster.
- Radio: SLZB-MR1 Z-Stack coordinator over TCP, `tcp://192.168.50.109:7638`.
  No USB passthrough, so the container can follow the CT to any node.
- Data: `/opt/appdata/zigbee2mqtt/data` on the CT rootfs, never in Git.
- Frontend: `https://zigbee.betlem.cloud` through Caddy, auth token required.
  LAN and tailnet only: Caddy answers `403` to both cloudflared nodes and there
  is no Cloudflare DNS record. `http://192.168.50.205:8099` works as a fallback
  behind the host firewall; there the token crosses the LAN in plain HTTP.
- Image: Zigbee2MQTT 2.14.4, pinned by digest. An upgrade may migrate the
  database, so take a copy of the data directory first.
- Monitoring: Uptime Kuma monitor 65 checks the frontend through Caddy and its
  certificate expiry. It does not prove that the radio or MQTT works.

**Only one Zigbee2MQTT may ever talk to the coordinator.** Two clients corrupt
the coordinator state and can break the network. `entrypoint.sh` refuses to
start until the migrated data exists and the operator created the marker file
`.haos-addon-disabled` after disabling the add-on.

## Broker connection

Zigbee2MQTT connects to `mqtts://mqtt.betlem.cloud:8883` as `zigbee2mqtt`,
client ID `oht-zigbee2mqtt`, with full certificate and hostname verification.

The host firewall drops forwarded connections from Docker bridge networks to
`192.168.50.205:8883`, so a same-host container cannot use the published port.
The `mqtt` stack therefore attaches the broker to the external network
`oht-mqtt` with the alias `mqtt.betlem.cloud`. Docker DNS resolves the name to
the broker container; the certificate still matches. The `mqtt` stack must be
running with this network before Zigbee2MQTT can start.

## Configuration and secrets

`configuration.yaml` is copied from the add-on because it holds the Zigbee
network key, PAN ID and device names. Do not regenerate or commit it.
`configuration.example.yaml` shows its expected shape.

Environment variables in `compose.yml` override the MQTT, serial, frontend,
Home Assistant and log settings. Zigbee2MQTT 2.x writes them into
`configuration.yaml` at every start (`onboarding.js`, "initial writing of
`ZIGBEE2MQTT_CONFIG_*` ENVs"), so the data directory holds the broker password
and the frontend token in plain text. Changing a Komodo secret takes effect at
the next start. The directory is secret anyway because of the network key.

| Komodo secret | Use |
| --- | --- |
| `MQTT_ZIGBEE2MQTT_PASSWORD` | Existing broker account, shared with `mqtt` |
| `Z2M_FRONTEND_AUTH_TOKEN` | Frontend login; random, at least 32 characters |

## Migration record

Cut over on 2026-12-21 with about 45 seconds of Zigbee outage. All 14 devices
came back without re-pairing, the network key, PAN IDs and channel are
unchanged, and Home Assistant kept its 96 MQTT entities. A container restart
rejoined on its own. The untouched copy of the add-on data is in
`/opt/appdata/zigbee2mqtt/haos-copy-2026-12-21` and is secret.

Not tested yet: Zigbee control while HAOS is stopped.

The steps below are the runbook that was used. Keep them for a rebuild.

## Preparation (no Zigbee outage)

1. Merge the PR. Resource Sync creates the `zigbee2mqtt` stack; it is not
   deployed. Create the Komodo secret `Z2M_FRONTEND_AUTH_TOKEN`.
2. On CT 205, reinstall the firewall from `stacks/mqtt/host` and check that
   `iptables -S DOCKER-USER` jumps to `OHT-MQTT` for both 8883 and 8099:

   ```sh
   install -m 750 host/firewall.sh /usr/local/sbin/oht-mqtt-firewall
   install -m 644 host/oht-mqtt-firewall.service /etc/systemd/system/
   systemctl daemon-reload && systemctl restart oht-mqtt-firewall.service
   ```

3. Redeploy the `mqtt` stack in Komodo. Every MQTT client reconnects within
   seconds. Check that HA, Zigbee2MQTT and Frigate are back and that
   `docker network inspect oht-mqtt` lists the broker with its alias.
4. Create the data root: `install -d -m 700 /opt/appdata/zigbee2mqtt/data`.
5. In HA, confirm the add-on still runs Zigbee2MQTT 2.14.4. If it was updated,
   bump `Z2M_IMAGE_TAG` to the same version and digest first.
6. Take a full HA backup and a CT 205 backup. Note the IDs.

## Cutover (Zigbee outage of about 10 minutes)

1. In HA, open the Zigbee2MQTT add-on: **Stop**, then turn off
   **Start on boot** and **Watchdog**. Do not uninstall it.
2. Confirm the retained `zigbee2mqtt/bridge/state` is `offline` and the
   add-on log ends with a clean shutdown.
3. Copy the add-on data directory (by default `/config/zigbee2mqtt` in HAOS:
   `configuration.yaml`, `database.db`, `coordinator_backup.json`,
   `state.json` and any other `*.yaml`; skip `log/`) to
   `/opt/appdata/zigbee2mqtt/data`. The easiest source is the backup ZIP from
   the frontend (Settings > Tools), downloaded before step 1; do not pair or
   rename devices after that. Keep an untouched copy in
   `/opt/appdata/zigbee2mqtt/haos-copy-<date>` for rollback.
4. In the copied `configuration.yaml`, delete only `mqtt.password`. The
   container writes the Komodo value back at start. Leave the network key,
   PAN IDs, channel and devices exactly as they are.
5. Set ownership and the marker:

   ```sh
   cd /opt/appdata/zigbee2mqtt/data
   chown -R root:root . && chmod 600 ./*.yaml ./*.db ./*.json
   touch .haos-addon-disabled
   ```

6. Deploy the `zigbee2mqtt` stack in Komodo and follow the log for
   `Connected to MQTT server`, the coordinator firmware line,
   `Currently N devices are joined` and `Zigbee2MQTT started`. N must match
   the device count the add-on frontend showed before step 1. The
   configuration lists more devices than are joined; that is expected.

## Verification

- `zigbee2mqtt/bridge/state` is `online`; the container is `healthy`.
- HA shows no new `_2` entities and no unavailable Zigbee entities. Both
  lights switch and return to their original state; the plug meters; the
  multisensor and plant sensor report.
- The frontend opens at `https://zigbee.betlem.cloud` with the token, and is
  unreachable from outside the LAN and tailnet.
- Restart the container once and confirm it rejoins without re-pairing.
- Stop HAOS for a few minutes in a quiet period: Zigbee devices must still
  answer over MQTT. Start HAOS and check that entities recover.

## Rollback

1. Stop the `zigbee2mqtt` stack in Komodo and confirm the container is gone.
   Remove `.haos-addon-disabled`.
2. If devices were paired, renamed or removed after cutover, copy the current
   data directory back to the add-on, otherwise keep the add-on data as is.
   A copied-back `configuration.yaml` carries the container values: set
   `frontend.port` back to `8099` and remove `advanced.log_directory` and
   `advanced.log_output` before starting the add-on.
3. In HA, start the add-on and turn **Start on boot** and **Watchdog** back on.
4. Verify entities and control as above. Never enable ZHA as a rollback.

## After the rollback period

- Uninstall the HAOS add-on only after about two weeks without issues, so not
  before 2027-01-04. Its HA sidebar panel no longer works; use the frontend
  URL or an HA web page panel.
- Ideally add an MQTT check that `zigbee2mqtt/bridge/state` is `online`.
- Retire the old HAOS Mosquitto separately, per `stacks/mqtt/README.md`.

## Logs

Zigbee2MQTT logs to stdout only (`advanced.log_output: ["console"]`). Read them
in Komodo or with `docker logs zigbee2mqtt`. Docker's `local` driver keeps
three rotated 10 MB files per container. They survive restarts but not a
redeploy, which recreates the container. Losing them is acceptable: the
network state lives in the data directory, not in the logs.

The add-on configuration sets `advanced.log_directory` to a `/config` path that
does not exist in the container, so `compose.yml` points it to
`/app/data/log/%TIMESTAMP%`. Nothing is written there unless file output is
enabled again.

For central log collection later, a collector on CT 205 (Promtail, Alloy,
Vector) can read container logs from the Docker API without changing this
stack. Switching `advanced.log_console_json` to `true` then makes the lines
easier to parse.

## Backups

The data directory is part of the CT 205 NAS backup. Zigbee2MQTT refreshes
`coordinator_backup.json` itself. An online CT backup is crash-consistent; for
a consistent copy, stop the container first. Treat every copy as secret: it
contains the network key.

## Validation

```sh
docker compose --env-file .env.example -f compose.yml config --quiet
sh -n entrypoint.sh
```
