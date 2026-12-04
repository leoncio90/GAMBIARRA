<div align="center">

# GAMBIARRA

**G**erenciador **A**utomatizado de **M**onitoramento, **B**ackups, **I**nfra, **A**utomação, **R**edes e **R**otinas **A**dministrativas

[Português](README.md) · [English](README.en.md) · [中文](README.zh-CN.md) · [Español](README.es.md) · [हिन्दी](README.hi.md) · [Français](README.fr.md) · [Русский](README.ru.md) · [日本語](README.ja.md) · [Deutsch](README.de.md) · [한국어](README.ko.md)

</div>

Ubuntu와 Docker 기반의 홈 서버(홈랩) 인프라: 참조용 Compose 파일, 백업 및 방화벽 스크립트, 처음부터 구축하고 운영하기 위한 문서입니다.

> IP 주소(`192.168.1.x`), 사용자(`usuario`), 버킷 및 프로젝트 이름(`SEU-BUCKET-GCS`, `SEU-PROJETO-GCP`)은 예시입니다. 사용하기 전에 본인의 값으로 바꾸세요.

## 서비스

| 서비스 | 포트 | 용도 |
|---|---|---|
| AdGuard Home | `53` / `3000` | DNS 및 광고 차단 |
| n8n | `5678` | 자동화 |
| RomM | `3300` | 레트로 게임 라이브러리 |
| Uptime Kuma | `3400` | 가동 상태 모니터링 및 알림 |
| Beszel | `3500` | 하드웨어, 디스크, 온도 지표 |
| Dozzle | `3600` | 컨테이너 로그 실시간 보기 |
| Homepage | `3700` | 통합 시작 페이지 |
| CloudBeaver | `3800` | 웹 데이터베이스 관리 도구 |

## 시작하기

1. [처음부터 구축하기](docs/montagem-do-zero.md)
2. [운영 매뉴얼](docs/manual-gambiarra.md)

> 가이드는 현재 포르투갈어(pt-BR)로 작성되어 있습니다. 번역을 환영합니다.

## 구조

- `composes/`: 서비스별 `docker-compose.yml`(비밀 정보 없음)
- `scripts/`: 로컬 및 오프사이트 백업(`restic`), 방화벽, SSH 강화, RomM 용량 제한, Uptime Kuma 알림
- `docs/`: 구축 가이드, 매뉴얼, PDF 생성기

## 규칙

- **`db-net` 네트워크:** 새 Docker 데이터베이스는 모두 외부 네트워크 `db-net`에 연결하여, LAN에 포트를 공개하지 않고도 CloudBeaver가 접근할 수 있게 합니다.
- **비밀 정보:** `.env`, 토큰, 키, `users.yml`은 저장소에 포함하지 않습니다(`.gitignore`가 차단).
- **Docker Socket Proxy:** 어떤 서비스도 `docker.sock`을 직접 마운트하지 않으며, 모두 읽기 전용 프록시를 사용합니다.

## 경고

스크립트는 방화벽, SSH, 백업을 변경합니다. 실행하기 전에 각 스크립트를 읽고, 서버에 모니터와 키보드를 연결한 상태에서 테스트하세요. 이 프로젝트에는 ROM이나 BIOS 파일이 포함되어 있지 않습니다. 사용할 권리가 있는 파일만 사용하세요.

## 라이선스

[MIT](LICENSE).
