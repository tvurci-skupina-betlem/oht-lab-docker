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
document type, and a chat over documents.

- LLM: Claude Haiku 5.5 (`claude-haiku-5-5`) through the Claude API's
  OpenAI-compatible endpoint (`openai-like` backend). The API key is the
  Komodo secret `PAPERLESS_AI_LLM_API_KEY`, billed per use in the Claude
  Console (a Claude subscription does not cover API use).
- Only Claude Haiku 5.5 works here: Paperless forces a tool call for
  suggestions, and Claude Opus 5.5 and Claude Sonnet 5.5 reject forced tool
  use with a 400.
- `PAPERLESS_AI_LLM_EXTRA_PARAMS` sets `temperature` to 1, because current
  Claude models reject the `0.1` that llama-index sends by default, and
  `max_tokens` so thinking and the answer fit.
- Document text leaves the network for every suggestion and chat message.
- Embeddings: `paraphrase-multilingual-MiniLM-L12-v2` (HuggingFace) computed
  locally on docker1; the Claude API has no embeddings endpoint. The model
  is cached in `data/hf_cache`. The LLM index is rebuilt nightly at 02:10
  (`PAPERLESS_LLM_INDEX_TASK_CRON`).
- Planned: move the LLM to Ollama on OHT-5 once it runs Linux. The native
  `ollama` backend turns thinking off for suggestions (`think=False`).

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
