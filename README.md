<div align="center">

# GAMBIARRA

**G**erenciador **A**utomatizado de **M**onitoramento, **B**ackups, **I**nfra, **A**utomação, **R**edes e **R**otinas **A**dministrativas

[Português](README.md) · [English](README.en.md) · [中文](README.zh-CN.md) · [Español](README.es.md) · [हिन्दी](README.hi.md) · [Français](README.fr.md) · [Русский](README.ru.md) · [日本語](README.ja.md) · [Deutsch](README.de.md) · [한국어](README.ko.md)

</div>

Infraestrutura de um servidor doméstico (homelab) com Ubuntu e Docker: composes de referência, scripts de backup e firewall, e documentação para montar e operar tudo do zero.

> Os endereços (`192.168.1.x`), o usuário (`usuario`) e os nomes de bucket e projeto (`SEU-BUCKET-GCS`, `SEU-PROJETO-GCP`) são exemplos. Troque pelos seus antes de usar.

## Serviços

| Serviço | Porta | Uso |
|---|---|---|
| AdGuard Home | `53` / `3000` | DNS e bloqueio de anúncios |
| n8n | `5678` | Automações |
| RomM | `3300` | Biblioteca de jogos retrô |
| Uptime Kuma | `3400` | Monitoramento de disponibilidade e alertas |
| Beszel | `3500` | Métricas de hardware, discos e temperaturas |
| Dozzle | `3600` | Visualizador de logs ao vivo |
| Homepage | `3700` | Painel inicial único |
| CloudBeaver | `3800` | Gerenciador web de bancos de dados |

## Por onde começar

1. [Montando do zero](docs/montagem-do-zero.md): ordem de instalação e teste de cada serviço.
2. [Manual de operação](docs/manual-gambiarra.md): portas, backups, restauração e segurança.

## Estrutura

- `composes/`: `docker-compose.yml` de cada serviço, sem segredos
- `scripts/`: backup local e off-site (`restic`), firewall, endurecimento de SSH, cota do RomM e pulsos para o Uptime Kuma
- `docs/`: guia de montagem, manual e gerador de PDF (`gerar-manual-pdf.py`)

## Convenções

- **Rede `db-net`:** todo banco Docker novo entra na rede externa `db-net`, para ficar acessível ao CloudBeaver sem publicar porta na rede local.
- **Segredos:** nenhum `.env`, token, chave ou `users.yml` entra no repositório (o `.gitignore` bloqueia).
- **Docker Socket Proxy:** nenhum serviço monta `docker.sock` diretamente; todos usam o proxy somente leitura.

## Aviso

Os scripts alteram firewall, SSH e backups. Leia cada um antes de executar e teste com monitor e teclado conectados ao servidor. O projeto não inclui ROMs nem BIOS: forneça apenas arquivos que você tem direito de usar.

## Licença

[MIT](LICENSE).
