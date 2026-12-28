# MQTT broker

Production since 2026-12-04: Home Assistant, Zigbee2MQTT and Frigate use this
TLS broker. No public DNS record or HTTP reverse proxy.

## Placement and availability

- One Mosquitto instance on `docker-ha1`, CT 205, `192.168.50.205`.
- CT rootfs is Ceph RBD and already a Proxmox HA resource on pve1-3.
- State: `/opt/appdata/mqtt/data` on that rootfs; not CephFS or a host bind mount.
- A node failure restarts the CT elsewhere, with an interruption. This is not
  a replicated broker cluster. Never run two brokers against this data directory.
- Internal name: `mqtt.betlem.cloud`, TLS port 8883 only.
- Old HAOS Mosquitto remains running but unused during the rollback period.

## Verified production state

- GitOps resource follows merged `main`; the preparation commit pin is removed.
- Home Assistant: `oht-homeassistant`, MQTT v5, system CA trust, hostname verified.
- Zigbee2MQTT: `oht-zigbee2mqtt`, MQTT over TLS, original radio/network unchanged.
  Runs on this host as the `zigbee2mqtt` stack since 2026-12-21.
- Frigate: `oht-frigate`, MQTT enabled with system CA trust.
- All 48 previously active MQTT entities preserved. Restored-state light control
  passed. Broker restart preserved a retained probe and all clients reconnected.
- DNS A record `.205` exists in Technitium. No public A.
- Certificate expiry: 2027-03-04. Certbot DNS-01 renewal timer is enabled; a
  staging renewal with the deployment hook succeeded.
- Uptime Kuma monitor 62 checks TCP availability and is up. A separate push
  monitor 63 is paused: automatic review blocked installation of a custom host
  monitor, so certificate-expiry alerting is **not configured**. Renewal works;
  do not represent the TCP monitor as a certificate or end-to-end MQTT check.
- A node failover/restore test was not performed; this would also affect Shlink.

## Same-host clients

The broker is also attached to the external Docker network `oht-mqtt` with
the alias `mqtt.betlem.cloud`. Containers on `docker-ha1`, such as
`zigbee2mqtt`, use it because the host firewall drops Docker bridge sources
that connect to the published port. TLS and hostname checks are unchanged.
Redeploy this stack after changing the network; all clients reconnect.

## Credentials and access

Komodo supplies these secrets. Usernames are fixed by `entrypoint.sh`:

| Secret | Username | Access |
| --- | --- | --- |
| `MQTT_HOMEASSISTANT_PASSWORD` | `homeassistant` | States and control |
| `MQTT_ZIGBEE2MQTT_PASSWORD` | `zigbee2mqtt` | Zigbee topics and discovery |
| `MQTT_FRIGATE_PASSWORD` | `frigate` | Frigate namespace only |
| `MQTT_HEALTH_PASSWORD` | `healthcheck` | Health topic write only |

These are MQTT passwords, not HA access tokens. The startup script atomically
generates a private hashed password file. Docker/Komodo administrators can read
the injected environment; restrict that administrative access. Password changes
require a broker restart, and connected clients must reconnect to reauthenticate.
Existing HAOS-generated service accounts do not migrate to this broker.

## Certificate renewal and host setup

For a new deployment, provision a publicly trusted certificate whose SAN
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

The healthcheck resolves the broker hostname to container loopback and performs
an authenticated QoS 1 publish. No dependency on LAN DNS for this check. Docker
marks failures unhealthy but does not automatically restart an unhealthy process;
external monitoring and an operational response remain deployment requirements.

## Migration and rollback checklist

1. For a future deployment, point the Komodo stack at reviewed `main` with no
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
8. Configure fixed, unique MQTT client IDs for the producers. Configure Frigate
   to use the same broker with its own account and TLS. Its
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

## Host files outside Docker Compose

The host is Debian 13 inside CT 205. Install distro packages `certbot` and
`python3-certbot-dns-cloudflare`. The DNS-01 credential is in
`/etc/letsencrypt/cloudflare.ini`, root-only mode 600, and is not in Git.
It is currently the existing Caddy zone DNS credential, securely copied during
provisioning. A separately scoped renewal token is a future improvement.

Certificate issue uses domain `mqtt.betlem.cloud`, a 45-second DNS propagation
wait and the DNS-01 plugin. `certbot.timer` is enabled. Reproduce the hook and
firewall from the checked-in host files:

```sh
install -m 750 host/deploy-certificate.sh \
  /etc/letsencrypt/renewal-hooks/deploy/50-mqtt
install -m 750 host/firewall.sh /usr/local/sbin/oht-mqtt-firewall
install -m 644 host/oht-mqtt-firewall.service /etc/systemd/system/
systemctl daemon-reload
systemctl enable --now oht-mqtt-firewall.service
/etc/letsencrypt/renewal-hooks/deploy/50-mqtt
certbot renew --cert-name mqtt.betlem.cloud --dry-run --run-deploy-hooks
```

The firewall applies only to forwarded connections originally destined for
`192.168.50.205:8883` or the Zigbee2MQTT frontend on `192.168.50.205:8099`.
It allows the LAN and tailnet, including established return traffic, and drops
other sources. It does not modify SSH or other Docker ports.
The systemd unit reapplies it with Docker, including after HA node relocation.

Backups before cutover: HA full backup `23bb421a` and today's CT 205 NAS backup.
Original MQTT settings and retained-message export are in the private operator
working directory on OHT-5, outside Git and Obsidian. Do not copy their values
into issues or documentation. Frigate's original runtime config is also on its
host as `config.yml.before-mqtt-20261204`.
