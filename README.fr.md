<div align="center">

# GAMBIARRA

**G**erenciador **A**utomatizado de **M**onitoramento, **B**ackups, **I**nfra, **A**utomação, **R**edes e **R**otinas **A**dministrativas

[Português](README.md) · [English](README.en.md) · [中文](README.zh-CN.md) · [Español](README.es.md) · [हिन्दी](README.hi.md) · [Français](README.fr.md) · [Русский](README.ru.md) · [日本語](README.ja.md) · [Deutsch](README.de.md) · [한국어](README.ko.md)

</div>

Infrastructure d'un serveur domestique (homelab) sous Ubuntu et Docker : fichiers Compose de référence, scripts de sauvegarde et de pare-feu, et documentation pour tout monter et exploiter de zéro.

> Les adresses IP (`192.168.1.x`), l'utilisateur (`usuario`) et les noms de bucket et de projet (`SEU-BUCKET-GCS`, `SEU-PROJETO-GCP`) sont des exemples. Remplacez-les par les vôtres avant utilisation.

## Services

| Service | Port | Usage |
|---|---|---|
| AdGuard Home | `53` / `3000` | DNS et blocage des publicités |
| n8n | `5678` | Automatisations |
| RomM | `3300` | Bibliothèque de jeux rétro |
| Uptime Kuma | `3400` | Surveillance de disponibilité et alertes |
| Beszel | `3500` | Métriques matériel, disques et températures |
| Dozzle | `3600` | Journaux de conteneurs en direct |
| Homepage | `3700` | Page d'accueil unique |
| CloudBeaver | `3800` | Gestionnaire web de bases de données |

## Par où commencer

1. [Montage de zéro](docs/montagem-do-zero.md)
2. [Manuel d'exploitation](docs/manual-gambiarra.md)

> Les guides sont rédigés en portugais (pt-BR). Les traductions sont les bienvenues.

## Structure

- `composes/`: un `docker-compose.yml` par service, sans secrets
- `scripts/`: sauvegarde locale et externe (`restic`), pare-feu, durcissement SSH, quota RomM et signaux vers Uptime Kuma
- `docs/`: guide de montage, manuel et générateur de PDF

## Conventions

- **Réseau `db-net` :** toute nouvelle base Docker rejoint le réseau externe `db-net` afin que CloudBeaver y accède sans publier de port sur le réseau local.
- **Secrets :** aucun `.env`, jeton, clé ou `users.yml` n'entre dans le dépôt (`.gitignore` les bloque).
- **Docker Socket Proxy :** aucun service ne monte `docker.sock` directement ; tous passent par le proxy en lecture seule.

## Avertissement

Les scripts modifient le pare-feu, SSH et les sauvegardes. Lisez chacun avant de l'exécuter et testez avec un écran et un clavier branchés au serveur. Le projet ne fournit ni ROM ni BIOS : n'utilisez que des fichiers dont vous avez le droit de vous servir.

## Licence

[MIT](LICENSE).
