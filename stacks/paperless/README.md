# Paperless-ngx

[Paperless-ngx](https://docs.paperless-ngx.com/) document archive with OCR.
Deployed on OHT-LAB via Komodo.

## Deployment model

- Mode: Docker Compose, single instance
- Target: docker1 (CT 201 on pve1)
- Images: `paperless-ngx` (`PAPERLESS_VERSION` pins the release),
  Postgres 18, Valkey, Gotenberg and Tika for Office documents and e-mail.
  Versions follow upstream `docker-compose.postgres-tika.yml`.
- Host port: `192.168.50.201:8010` (`8000` is taken by Portainer)
- Hostname: `paperless.betlem.cloud`. In the LAN it resolves to Caddy
  directly (split horizon). From the internet it goes through the
  Cloudflare Tunnel, which limits one request to 100 MB.
- OCR: `ces+eng`. The Czech language pack is installed at container start
  (`PAPERLESS_OCR_LANGUAGES`), so the first start needs internet access.

## AI

Paperless has built-in AI: suggestions for title, tags, correspondent and
document type, and a chat over documents. The models run in Ollama on OHT-5
(`192.168.50.44`, RTX 2060 SUPER 8 GB), not on docker1.

- LLM: `qwen3.5-paperless`, a local Ollama variant of `qwen3.5:9b` with
  `num_ctx 8192` and `temperature 0.2`. It is reached through the
  OpenAI-compatible endpoint (`openai-like`), because only that endpoint
  accepts `reasoning_effort: none`. With thinking on, one suggestion takes
  about a minute instead of a few seconds.
- Embeddings: `bge-m3` through the native Ollama API. The LLM index is
  rebuilt nightly at 02:10 (`PAPERLESS_LLM_INDEX_TASK_CRON`).
- OHT-5 is a desktop. When it is off, AI suggestions and chat fail, but
  consumption and OCR keep working.
- On OHT-5: `OLLAMA_HOST=0.0.0.0:11434` (user environment) and a Windows
  Firewall rule that allows TCP 11434 only from `192.168.50.201`.
- Recreate the model variant:

  ```text
  FROM qwen3.5:9b
  PARAMETER num_ctx 8192
  PARAMETER temperature 0.2
  ```

  `ollama create qwen3.5-paperless -f Modelfile`

## Storage

pve1 ZFS `hdd/paperless` (zstd, `xattr=sa`, quota 500G) is passed to
CT 201 as bind mount `mp4` → `/mnt/paperless` with `backup=0`. Its
directories belong to UID/GID `101000` on pve1 (`1000` in the container).

| Path in `/mnt/paperless` | Content |
| --- | --- |
| `media/` | Originals, archived PDF/A versions, thumbnails |
| `data/` | Search index, classifier model, logs |
| `consume/` | Inbox; files dropped here are imported and removed |
| `export/` | Nightly `document_exporter` output (documents + metadata) |
| `db-dump/` | Nightly `pg_dump`, 14 days |

- Postgres ← `/opt/appdata/paperless/postgres` on the CT 201 rootfs (NVMe).
- Valkey ← `/opt/appdata/paperless/valkey`.
- Files on disk follow
  `{{ created_year }}/{{ correspondent }}/{{ created }} {{ title }}`, so the
  archive stays readable without Paperless.

## Backup

Runs on pve1, outside this repository:

1. `paperless-backup.timer` (03:45) runs `document_exporter` into
   `export/` and `pg_dump` into `db-dump/`, then replicates
   `hdd/paperless` to `backup/replica/paperless` with syncoid.
2. sanoid snapshots `hdd/paperless` every hour.

Restore: deploy the stack with an empty database directory, then
`docker exec -it paperless-webserver document_importer
/usr/src/paperless/export`, or restore `db-dump/` with `pg_restore` and
keep `media/` as it is.

## First run

1. Create the admin user:
   `docker exec -it paperless-webserver createsuperuser`.
2. Turn on two-factor authentication in the profile (public hostname).
3. Set up mail fetching, workflows and the mobile app as needed.
