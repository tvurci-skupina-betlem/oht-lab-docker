# MQTT broker

Preparation only: this stack does not replace the live HAOS broker until the
cutover checklist is completed. No public DNS record or HTTP reverse proxy.

## Placement and availability

- One Mosquitto instance on `docker-ha1`, CT 205, `192.168.50.205`.
- CT rootfs is Ceph RBD and already a Proxmox HA resource on pve1-3.
- State: `/opt/appdata/mqtt/data` on that rootfs; not CephFS or a host bind mount.
- A node failure restarts the CT elsewhere, with an interruption. This is not
  a replicated broker cluster. Never run two brokers against this data directory.
- Planned internal name: `mqtt.betlem.cloud`, TLS port 8883 only.
- Existing HAOS Mosquitto remains the production broker during preparation.

## Credentials and access

Komodo supplies these secrets. Usernames are fixed by `entrypoint.sh`:

| Secret | Username | Access |
| --- | --- | --- |
| `MQTT_HOMEASSISTANT_PASSWORD` | `homeassistant` | Discovery, states and control |
| `MQTT_ZIGBEE2MQTT_PASSWORD` | `zigbee2mqtt` | Zigbee topics and discovery |
| `MQTT_FRIGATE_PASSWORD` | `frigate` | Frigate namespace only |
| `MQTT_HEALTH_PASSWORD` | `healthcheck` | Health topic write only |

These are MQTT passwords, not HA access tokens. The startup script atomically
generates a private hashed password file. Docker/Komodo administrators can read
the injected environment; restrict that administrative access. Password changes
require a broker restart, and connected clients must reconnect to reauthenticate.
Existing HAOS-generated service accounts do not migrate to this broker.

## TLS deployment gate

Before first deployment, provision a publicly trusted certificate whose SAN
includes `mqtt.betlem.cloud`, using DNS-01 without publishing the broker publicly.
Provide a renewal process, expiry alert, and a broker reload after renewal.
No ACME account, DNS credential or certificate material belongs in Git.

Private host files under `MQTT_TLS_ROOT`:

- `fullchain.pem`: certificate and intermediate chain, readable by uid 1883.
- `privkey.pem`: private key, `root:1883`, mode 640; directory mode 750.

Renew both as a coherent pair. Keep the mounted directory itself stable; atomic
replacement of files inside it is supported. Send SIGHUP to Mosquitto after
renewal and confirm the served certificate. The container uses its system CA
bundle and checks the hostname; do not disable certificate validation on clients.

The healthcheck resolves the planned hostname to container loopback and performs
an authenticated QoS 1 publish. No dependency on LAN DNS for this check. Docker
marks failures unhealthy but does not automatically restart an unhealthy process;
external monitoring and an operational response remain deployment requirements.

## Cutover checklist

1. Merge the reviewed PR, then point the staged Komodo stack at `main` with no
   feature commit pin. Keep automatic deployment and image updates off.
2. Verify CT 205 backup, free storage, quorum, shared storage, fencing and current
   HA node placement. A planned failover test affects other CT 205 services;
   schedule it separately. Proxmox HA is not a backup or zero-loss guarantee.
3. Provision TLS and renewal, internal DNS, client credentials and monitoring.
   Keep 8883 restricted to the intended LAN/tailnet clients. Do not expose 1883
   or publish this hostname through the Cloudflare HTTP tunnel.
4. Deploy the new broker and verify TLS, rejected anonymous/wrong passwords,
   allowed publish/subscribe and denied cross-account access. Confirm health
   and retained-message survival through a controlled broker restart.
5. Take a fresh HA backup including Mosquitto and Zigbee2MQTT. Save current
   broker settings and inventory **all** clients, not just the three known ones.
   Record discovery topics, availability, sessions, QoS and automations.
6. During a short maintenance window, stop Zigbee2MQTT and other producers;
   switch HA's MQTT integration to the new host, port and HA-specific account
   with TLS verification. Save the original integration for rollback without
   creating two MQTT integrations or deleting entities. Verify discovery prefix
   remains `homeassistant` and existing unique IDs remain unchanged.
7. Switch Zigbee2MQTT MQTT settings only, using the separate account and TLS.
   Preserve `base_topic: zigbee2mqtt`, all device identities, database, network
   keys and radio settings. Keep ZHA disabled. Start only one Zigbee2MQTT.
   Allow discovery to republish and verify existing HA entity IDs and controls.
8. Configure fixed, unique MQTT client IDs for the producers. Configure Frigate to use the same broker with its own account and TLS. Its
   live configuration is outside this repo; back it up before editing. Check
   Frigate's default CA trust behavior for the installed version, events,
   snapshots and integration entities. Restart Frigate to republish state. No
   camera/radio changes are required.
9. Verify both lights with state reads and a restored-state control test, plug
   metering, fresh presence and sleeping plant reports, availability, helpers,
   Energy statistics and all relevant automations. Check broker and client logs.
10. Keep the old broker available but unused for a rollback period. Stop and
    disable it only after the client inventory and end-to-end checks pass.

## Message continuity and rollback

Fresh brokers have no retained messages or sessions. Discovery is normally
republished by clients, but inventory and migrate other necessary retained state
explicitly. Do not blindly replay retained commands. The old broker database is
not live replication; copying it requires stopped brokers and compatible versions.
QoS 0 events during disconnection can be lost. Even with persistence, abrupt
failure can lose changes since the last save; this broker is not an event archive.

Rollback: stop producers, restore HA's old broker settings and client credentials,
restore Zigbee2MQTT/Frigate MQTT settings, then restart producers once. Keep the
radio, Zigbee network and entity unique IDs unchanged. Never enable ZHA as a
broker rollback step. Review events/settings created since cutover rather than
assuming the old broker contains them.

## Backups and validation

Back up CT 205, credentials, TLS renewal configuration and `MQTT_DATA_ROOT`.
For a consistent broker copy, stop the broker before copying its persisted data;
an online VM snapshot is crash-consistent, not a proof of a successful restore.
Restore-test on an isolated network with no clients before relying on recovery.

```sh
docker compose --env-file .env.example -f compose.yml config --quiet
# Linux host with Docker and OpenSSL; isolated, no published ports:
sudo sh ../../scripts/test-mqtt.sh
```

This checks Compose syntax without starting a broker. Validation placeholders
are never production credentials. TLS files and secrets are mandatory at runtime.

References: [Mosquitto configuration](https://mosquitto.org/man/mosquitto-conf-5.html),
[Frigate integration](https://docs.frigate.video/integrations/home-assistant/).
