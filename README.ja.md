<div align="center">

# GAMBIARRA

**G**erenciador **A**utomatizado de **M**onitoramento, **B**ackups, **I**nfra, **A**utomação, **R**edes e **R**otinas **A**dministrativas

[Português](README.md) · [English](README.en.md) · [中文](README.zh-CN.md) · [Español](README.es.md) · [हिन्दी](README.hi.md) · [Français](README.fr.md) · [Русский](README.ru.md) · [日本語](README.ja.md) · [Deutsch](README.de.md) · [한국어](README.ko.md)

</div>

UbuntuとDockerで動かす自宅サーバー(ホームラボ)のインフラ:参照用のComposeファイル、バックアップとファイアウォールのスクリプト、ゼロから構築・運用するためのドキュメントです。

> IPアドレス(`192.168.1.x`)、ユーザー(`usuario`)、バケット名とプロジェクト名(`SEU-BUCKET-GCS`、`SEU-PROJETO-GCP`)は例です。使用前にご自身の値に置き換えてください。

## サービス

| サービス | ポート | 用途 |
|---|---|---|
| AdGuard Home | `53` / `3000` | DNSと広告ブロック |
| n8n | `5678` | 自動化 |
| RomM | `3300` | レトロゲームライブラリ |
| Uptime Kuma | `3400` | 稼働監視とアラート |
| Beszel | `3500` | ハードウェア・ディスク・温度のメトリクス |
| Dozzle | `3600` | コンテナログのライブ表示 |
| Homepage | `3700` | 統合スタートページ |
| CloudBeaver | `3800` | Web版データベース管理 |

## はじめに

1. [ゼロから構築する](docs/montagem-do-zero.md)
2. [運用マニュアル](docs/manual-gambiarra.md)

> ガイドは現在ポルトガル語(pt-BR)で書かれています。翻訳を歓迎します。

## 構成

- `composes/`: サービスごとの `docker-compose.yml`(秘密情報なし)
- `scripts/`: ローカル/オフサイトのバックアップ(`restic`)、ファイアウォール、SSH強化、RomMの容量制限、Uptime Kumaへの通知
- `docs/`: 構築ガイド、マニュアル、PDF生成ツール

## 規約

- **`db-net` ネットワーク:** 新しいDockerデータベースはすべて外部ネットワーク `db-net` に参加し、LANにポートを公開せずにCloudBeaverから接続できるようにします。
- **秘密情報:** `.env`、トークン、鍵、`users.yml` はリポジトリに含めません(`.gitignore` で除外)。
- **Docker Socket Proxy:** どのサービスも `docker.sock` を直接マウントせず、読み取り専用のプロキシを使います。

## 注意

スクリプトはファイアウォール、SSH、バックアップを変更します。実行前に必ず内容を読み、サーバーにモニターとキーボードを接続した状態でテストしてください。本プロジェクトにROMやBIOSは含まれません。使用する権利のあるファイルのみをお使いください。

## ライセンス

[MIT](LICENSE).
