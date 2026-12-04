<div align="center">

# GAMBIARRA

**G**erenciador **A**utomatizado de **M**onitoramento, **B**ackups, **I**nfra, **A**utomação, **R**edes e **R**otinas **A**dministrativas

[Português](README.md) · [English](README.en.md) · [中文](README.zh-CN.md) · [Español](README.es.md) · [हिन्दी](README.hi.md) · [Français](README.fr.md) · [Русский](README.ru.md) · [日本語](README.ja.md) · [Deutsch](README.de.md) · [한국어](README.ko.md)

</div>

Home server (homelab) infrastructure on Ubuntu and Docker: reference Compose files, backup and firewall scripts, and documentation to build and run everything from scratch.

> IP addresses (`192.168.1.x`), the user (`usuario`) and the bucket/project names (`SEU-BUCKET-GCS`, `SEU-PROJETO-GCP`) are examples. Replace them with your own before use.

## Services

| Service | Port | Purpose |
|---|---|---|
| AdGuard Home | `53` / `3000` | DNS and ad blocking |
| n8n | `5678` | Automation |
| RomM | `3300` | Retro game library |
| Uptime Kuma | `3400` | Uptime monitoring and alerts |
| Beszel | `3500` | Hardware, disk and temperature metrics |
| Dozzle | `3600` | Live container logs |
| Homepage | `3700` | Single start page |
| CloudBeaver | `3800` | Web database manager |

## Where to start

1. [Building from scratch](docs/montagem-do-zero.md)
2. [Operations manual](docs/manual-gambiarra.md)

> The guides are currently written in Portuguese (pt-BR). Translations are welcome.

## Structure

- `composes/`: one `docker-compose.yml` per service, no secrets
- `scripts/`: local and off-site backup (`restic`), firewall, SSH hardening, RomM quota, Uptime Kuma pings
- `docs/`: build guide, manual and PDF generator

## Conventions

- **`db-net` network:** every new Docker database joins the external `db-net` network so CloudBeaver can reach it without publishing a port on the LAN.
- **Secrets:** no `.env`, token, key or `users.yml` is committed (`.gitignore` blocks them).
- **Docker Socket Proxy:** no service mounts `docker.sock` directly; all use the read-only proxy.

## Warning

The scripts change firewall, SSH and backups. Read each one before running it and test with a monitor and keyboard attached to the server. The project ships no ROMs or BIOS files: only use files you have the right to use.

## License

[MIT](LICENSE).
