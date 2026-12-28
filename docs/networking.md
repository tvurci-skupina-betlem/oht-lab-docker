# Networking

Document externally reachable services, internal-only services, host ports,
reverse proxy routes, and tunnel dependencies here.

## Conventions

- Keep public hostnames explicit in stack README files.
- Avoid accidental host port conflicts.
- Prefer a shared reverse proxy network for HTTP services.
- Document whether a service is public, private, or VPN-only.

## Inventory

| Service        | Hostname                  | Node    | Host Port | Exposure |
| -------------- | ------------------------- | ------- | --------- | -------- |
| Homepage       | homepage.betlem.cloud     | docker3 | 3000      | 🔒       |
| Home Assistant | ha.betlem.cloud           | VM 303  | 8123      | 🔓       |
| Dynacat        | dynacat.betlem.cloud      | docker3 | 8084      | 🔒       |
| Glance         | glance.betlem.cloud       | docker3 | 8082      | 🔒       |
| Dashwise       | dashwise.betlem.cloud     | docker3 | 3016      | 🔒       |
| SearXNG        | search.betlem.cloud       | docker3 | 8095      | 🔒       |
| Vaultwarden    | vault.betlem.cloud        | docker3 | 8081      | 🔓       |
| Forgejo        | git.betlem.cloud          | docker4 | 3000      | 🔓       |
| Forgejo SSH    | 192.168.50.204            | docker4 | 2222      | LAN only |
| Bambuddy       | bumbuddy.betlem.cloud     | docker2 | 8000      | 🔓       |
| Trek           | trek.betlem.cloud         | docker2 | 3000      | 🔓       |
| Mealie         | kucharka.betlem.cloud     | docker2 | 9925      | 🔓       |
| OdoDash        | auta.betlem.cloud         | docker2 | 5050      | 🔒       |
| Euro-Office    | office.sapoutdoor.cloud   | docker2 | 8091      | 🔓       |
| SoulSync       | soulsync.betlem.cloud     | docker4 | 8008      | 🔒       |
| Navidrome      | music.betlem.cloud        | docker4 | 4533      | 🔓       |
| Lidarr         | lidarr.betlem.cloud       | docker4 | 8686      | 🔒       |
| slskd          | slskd.betlem.cloud        | docker4 | 5030      | 🔒       |
| Explo          | explo.betlem.cloud        | docker4 | 7288      | 🔒       |
| Mornye         | mornye.betlem.cloud       | docker4 | 8085      | 🔒       |
| qBittorrent    | downloads.betlem.cloud    | docker4 | 8080      | 🔒       |
| Prowlarr       | prowlarr.betlem.cloud     | docker4 | 9696      | 🔒       |
| Sonarr         | sonarr.betlem.cloud       | docker4 | 8989      | 🔒       |
| Radarr         | radarr.betlem.cloud       | docker4 | 7878      | 🔒       |
| Bazarr         | bazarr.betlem.cloud       | docker4 | 6767      | 🔒       |
| Feishin        | player.betlem.cloud       | docker1 | 9180      | 🔒       |
| Komodo Core    | komodo.betlem.cloud       | docker2 | 9120      | 🔓       |
| Dockge         | dockge.betlem.cloud       | docker2 | 5001      | 🔒       |
| Technitium 1   | 10.10.10.10, .105         | docker5 | 53, 5380  | LAN only |
| Technitium 2   | 10.10.10.11, .201         | docker1 | 53, 5380  | LAN only |
| Jellyfin       | jellyfin.betlem.cloud     | docker1 | 8096      | 🔓       |
| Frigate        | frigate.betlem.cloud      | docker1 | 8971      | 🔓       |
| Frigate RTSP   | 192.168.50.201            | docker1 | 8554/8555 | LAN only |
| Immich         | immich.betlem.cloud       | docker1 | 2283      | 🔓       |
| Paperless-ngx  | paperless.betlem.cloud    | docker1 | 8010      | 🔓       |
| Uptime Kuma    | uptimekuma.betlem.cloud   | docker2 | 3001      | 🔒       |
| Beszel         | beszel.betlem.cloud       | docker3 | 8090      | 🔒       |
| Beszel agents  | (none, SSH from hub)      | all     | 30876     | LAN only |
| NetBox         | netbox.betlem.cloud       | docker3 | 8000      | 🔓       |
| Diode          | (none, gRPC)              | docker3 | 8080      | LAN only |
| Homepage dev   | homepage-dev.betlem.cloud | docker3 | 3010      | 🔒       |
| Glance dev     | glance-dev.betlem.cloud   | docker3 | 8083      | 🔒       |
| Dynacat dev    | dynacat-dev.betlem.cloud  | docker3 | 8085      | 🔒       |
| PairDrop       | drop.hlav.ac              | docker3 | 3030      | 🔓       |
| Zigbee2MQTT    | zigbee.betlem.cloud       | CT 205  | 8099      | 🔒       |
| MQTT broker    | mqtt.betlem.cloud         | CT 205  | 8883      | LAN only |
| Shlink         | hlav.ac                   | CT 205  | 8080      | 🔓       |
| Shlink admin   | shlink.betlem.cloud       | CT 205  | 8081      | 🔒       |
| hlav.ac family | hlav.ac/, /novy           | CT 205  | 8082      | 🔓       |

🔓 Public exposure means a `CNAME` record has been set up at Cloudflare DNS.
🔒 Private exposure means only Betlem local DNS resolves the name. Its wildcard
record sends every `*.betlem.cloud` name to Caddy, so a new private service
needs only a Caddy site.
