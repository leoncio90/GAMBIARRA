<div align="center">

# GAMBIARRA

**G**erenciador **A**utomatizado de **M**onitoramento, **B**ackups, **I**nfra, **A**utomação, **R**edes e **R**otinas **A**dministrativas

[Português](README.md) · [English](README.en.md) · [中文](README.zh-CN.md) · [Español](README.es.md) · [हिन्दी](README.hi.md) · [Français](README.fr.md) · [Русский](README.ru.md) · [日本語](README.ja.md) · [Deutsch](README.de.md) · [한국어](README.ko.md)

</div>

基于 Ubuntu 和 Docker 的家用服务器(homelab)基础设施:参考 Compose 文件、备份与防火墙脚本,以及从零搭建和运维的文档。

> IP 地址(`192.168.1.x`)、用户名(`usuario`)以及存储桶和项目名称(`SEU-BUCKET-GCS`、`SEU-PROJETO-GCP`)均为示例。使用前请替换为您自己的值。

## 服务

| 服务 | 端口 | 用途 |
|---|---|---|
| AdGuard Home | `53` / `3000` | DNS 与广告拦截 |
| n8n | `5678` | 自动化 |
| RomM | `3300` | 复古游戏库 |
| Uptime Kuma | `3400` | 可用性监控与告警 |
| Beszel | `3500` | 硬件、磁盘与温度指标 |
| Dozzle | `3600` | 容器日志实时查看 |
| Homepage | `3700` | 统一起始页 |
| CloudBeaver | `3800` | Web 数据库管理工具 |

## 从哪里开始

1. [从零搭建](docs/montagem-do-zero.md)
2. [运维手册](docs/manual-gambiarra.md)

> 文档目前使用葡萄牙语(pt-BR)编写,欢迎贡献翻译。

## 结构

- `composes/`: 每个服务一个 `docker-compose.yml`,不含机密信息
- `scripts/`: 本地与异地备份(`restic`)、防火墙、SSH 加固、RomM 配额、向 Uptime Kuma 发送心跳
- `docs/`: 搭建指南、手册和 PDF 生成器

## 约定

- **`db-net` 网络:** 每个新的 Docker 数据库都加入外部网络 `db-net`,使 CloudBeaver 无需在局域网开放端口即可访问。
- **机密信息:** 任何 `.env`、令牌、密钥或 `users.yml` 都不会提交到仓库(`.gitignore` 已拦截)。
- **Docker Socket Proxy:** 没有任何服务直接挂载 `docker.sock`,全部通过只读代理访问。

## 警告

这些脚本会修改防火墙、SSH 和备份。运行前请逐个阅读,并在服务器连接显示器和键盘的情况下测试。本项目不包含 ROM 或 BIOS 文件:请仅使用您有权使用的文件。

## 许可证

[MIT](LICENSE).
