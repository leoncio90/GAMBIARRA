<div align="center">

# GAMBIARRA

**G**erenciador **A**utomatizado de **M**onitoramento, **B**ackups, **I**nfra, **A**utomação, **R**edes e **R**otinas **A**dministrativas

[Português](README.md) · [English](README.en.md) · [中文](README.zh-CN.md) · [Español](README.es.md) · [हिन्दी](README.hi.md) · [Français](README.fr.md) · [Русский](README.ru.md) · [日本語](README.ja.md) · [Deutsch](README.de.md) · [한국어](README.ko.md)

</div>

Infrastruktur für einen Heimserver (Homelab) mit Ubuntu und Docker: Compose-Referenzdateien, Backup- und Firewall-Skripte sowie Dokumentation, um alles von Grund auf aufzubauen und zu betreiben.

> IP-Adressen (`192.168.1.x`), der Benutzer (`usuario`) sowie Bucket- und Projektnamen (`SEU-BUCKET-GCS`, `SEU-PROJETO-GCP`) sind Beispiele. Ersetzen Sie sie vor der Verwendung durch Ihre eigenen.

## Dienste

| Dienst | Port | Zweck |
|---|---|---|
| AdGuard Home | `53` / `3000` | DNS und Werbeblocker |
| n8n | `5678` | Automatisierung |
| RomM | `3300` | Retro-Spielebibliothek |
| Uptime Kuma | `3400` | Verfügbarkeitsüberwachung und Warnungen |
| Beszel | `3500` | Hardware-, Festplatten- und Temperaturmetriken |
| Dozzle | `3600` | Live-Container-Logs |
| Homepage | `3700` | Zentrale Startseite |
| CloudBeaver | `3800` | Web-Datenbankverwaltung |

## Einstieg

1. [Aufbau von Grund auf](docs/montagem-do-zero.md)
2. [Betriebshandbuch](docs/manual-gambiarra.md)

> Die Anleitungen sind auf Portugiesisch (pt-BR) verfasst. Übersetzungen sind willkommen.

## Struktur

- `composes/`: eine `docker-compose.yml` pro Dienst, ohne Geheimnisse
- `scripts/`: lokale und externe Backups (`restic`), Firewall, SSH-Härtung, RomM-Kontingent und Signale an Uptime Kuma
- `docs/`: Aufbauanleitung, Handbuch und PDF-Generator

## Konventionen

- **Netzwerk `db-net`:** Jede neue Docker-Datenbank tritt dem externen Netzwerk `db-net` bei, damit CloudBeaver sie erreicht, ohne einen Port im lokalen Netz zu veröffentlichen.
- **Geheimnisse:** Keine `.env`, Tokens, Schlüssel oder `users.yml` gelangen ins Repository (`.gitignore` blockiert sie).
- **Docker Socket Proxy:** Kein Dienst bindet `docker.sock` direkt ein; alle nutzen den schreibgeschützten Proxy.

## Warnung

Die Skripte ändern Firewall, SSH und Backups. Lesen Sie jedes Skript vor der Ausführung und testen Sie mit am Server angeschlossenem Monitor und Tastatur. Das Projekt enthält keine ROMs oder BIOS-Dateien: Verwenden Sie nur Dateien, zu deren Nutzung Sie berechtigt sind.

## Lizenz

[MIT](LICENSE).
