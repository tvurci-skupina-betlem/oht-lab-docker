# SearXNG

Private metasearch engine, deployed on OHT-LAB via Komodo. Outgoing searches
go through a VPN tunnel (gluetun).

## Deployment model

- Mode: Docker Compose
- Target: docker3 (needs `/dev/net/tun` in the LXC)
- Reverse proxy: Caddy, LAN and tailnet only
- Hostname: `search.betlem.cloud`
- Host port: `8095` on `192.168.50.203`, published by the `gluetun` service
- Config: `settings.yml` in this folder (read-only mount); no other state

## Secrets (Komodo)

- `SEARXNG_SECRET`: random string, signs SearXNG cookies.
- `SEARXNG_WIREGUARD_PRIVATE_KEY`: `PrivateKey` from the provider's WireGuard
  config file.

## Checks

```sh
docker logs searxng-gluetun | grep -i "public ip"
docker exec searxng-gluetun wget -qO- https://ipinfo.io/ip
```

## Upgrades

Bump `GLUETUN_IMAGE_TAG` / `SEARXNG_IMAGE_TAG` in
`komodo/resources/stacks.compose.toml`.
