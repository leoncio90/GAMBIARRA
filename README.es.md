<div align="center">

# GAMBIARRA

**G**erenciador **A**utomatizado de **M**onitoramento, **B**ackups, **I**nfra, **A**utomação, **R**edes e **R**otinas **A**dministrativas

[Português](README.md) · [English](README.en.md) · [中文](README.zh-CN.md) · [Español](README.es.md) · [हिन्दी](README.hi.md) · [Français](README.fr.md) · [Русский](README.ru.md) · [日本語](README.ja.md) · [Deutsch](README.de.md) · [한국어](README.ko.md)

</div>

Infraestructura de un servidor doméstico (homelab) con Ubuntu y Docker: archivos Compose de referencia, scripts de copia de seguridad y cortafuegos, y documentación para montar y operar todo desde cero.

> Las direcciones IP (`192.168.1.x`), el usuario (`usuario`) y los nombres de bucket y proyecto (`SEU-BUCKET-GCS`, `SEU-PROJETO-GCP`) son ejemplos. Cámbielos por los suyos antes de usarlos.

## Servicios

| Servicio | Puerto | Uso |
|---|---|---|
| AdGuard Home | `53` / `3000` | DNS y bloqueo de anuncios |
| n8n | `5678` | Automatizaciones |
| RomM | `3300` | Biblioteca de juegos retro |
| Uptime Kuma | `3400` | Monitoreo de disponibilidad y alertas |
| Beszel | `3500` | Métricas de hardware, discos y temperatura |
| Dozzle | `3600` | Registros de contenedores en vivo |
| Homepage | `3700` | Página de inicio única |
| CloudBeaver | `3800` | Gestor web de bases de datos |

## Por dónde empezar

1. [Montaje desde cero](docs/montagem-do-zero.md)
2. [Manual de operación](docs/manual-gambiarra.md)

> Las guías están escritas en portugués (pt-BR). Las traducciones son bienvenidas.

## Estructura

- `composes/`: un `docker-compose.yml` por servicio, sin secretos
- `scripts/`: copias de seguridad locales y externas (`restic`), cortafuegos, endurecimiento de SSH, cuota de RomM y avisos a Uptime Kuma
- `docs/`: guía de montaje, manual y generador de PDF

## Convenciones

- **Red `db-net`:** toda base de datos Docker nueva entra en la red externa `db-net` para que CloudBeaver la alcance sin publicar puertos en la red local.
- **Secretos:** ningún `.env`, token, clave o `users.yml` entra en el repositorio (`.gitignore` lo bloquea).
- **Docker Socket Proxy:** ningún servicio monta `docker.sock` directamente; todos usan el proxy de solo lectura.

## Aviso

Los scripts modifican el cortafuegos, SSH y las copias de seguridad. Lea cada uno antes de ejecutarlo y pruebe con monitor y teclado conectados al servidor. El proyecto no incluye ROMs ni BIOS: use solo archivos que tenga derecho a usar.

## Licencia

[MIT](LICENSE).
