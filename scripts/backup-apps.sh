#!/usr/bin/env bash
# Backup diário consistente dos apps da Fase B no HD (/mnt/backup/apps).
# - SQLite online backup API (Uptime Kuma e Beszel) + PRAGMA integrity_check
# - Chave privada id_ed25519 do Beszel Hub (via docker cp) e users.yml do Dozzle
# - pg_dump comprimido do romm-db (PostgreSQL 16), config.yml e saves/assets do RomM
# Guarda as 7 cópias mais recentes com permissão 600 (contém chave do Beszel e users.yml).
set -euo pipefail
umask 077
export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin

DESTINO="${DESTINO:-/mnt/backup/apps}"
MANTER="${MANTER:-7}"
LOCK="/tmp/backup-apps.lock"

exec 9>"$LOCK"
flock -n 9 || { echo "$(date -Is) ERRO: outro backup-apps em andamento" >&2; exit 1; }

[ -d "$DESTINO" ] && [ -w "$DESTINO" ] || {
  echo "$(date -Is) ERRO: $DESTINO não existe ou sem permissão (HD montado?)" >&2
  exit 1
}

TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

mkdir -p "$TMP/uptime-kuma" "$TMP/beszel" "$TMP/dozzle" "$TMP/romm"

# 1. Cópia consistente dos bancos SQLite (WAL) + checagem de integridade
python3 - "$TMP" <<'PY'
import os, sqlite3, sys

tmp = sys.argv[1]
dbs = [
    ("/home/usuario/uptime-kuma/data/kuma.db", os.path.join(tmp, "uptime-kuma", "kuma.db")),
    ("/home/usuario/beszel/beszel_data/data.db", os.path.join(tmp, "beszel", "data.db")),
    ("/home/usuario/beszel/beszel_data/auxiliary.db", os.path.join(tmp, "beszel", "auxiliary.db")),
]

for src_path, dst_path in dbs:
    src = sqlite3.connect(f"file:{src_path}?mode=ro", uri=True, timeout=30)
    dst = sqlite3.connect(dst_path)
    try:
        src.backup(dst)
        ok = dst.execute("PRAGMA integrity_check").fetchone()[0]
    finally:
        dst.close()
        src.close()
    if ok != "ok":
        sys.exit(f"integridade falhou em {src_path}: {ok}")
PY

# 2. Arquivos complementares de Uptime Kuma, Beszel e Dozzle
[ -f /home/usuario/uptime-kuma/data/db-config.json ] && cp -p /home/usuario/uptime-kuma/data/db-config.json "$TMP/uptime-kuma/"
if [ -d /home/usuario/uptime-kuma/data/upload ]; then
  tar -cf - -C /home/usuario/uptime-kuma/data upload | tar -xf - -C "$TMP/uptime-kuma"
fi

# Chave privada do Beszel Hub (pertence a root no bind mount; lida via docker cp)
docker cp beszel:/beszel_data/id_ed25519 - | tar -xOf - id_ed25519 > "$TMP/beszel/id_ed25519"
chmod 600 "$TMP/beszel/id_ed25519"
[ -s "$TMP/beszel/id_ed25519" ] || { echo "$(date -Is) ERRO: id_ed25519 vazio" >&2; exit 1; }

[ -f /home/usuario/dozzle/data/users.yml ] && cp -p /home/usuario/dozzle/data/users.yml "$TMP/dozzle/"

# 3. Dump lógico do PostgreSQL do RomM (romm-db), config.yml e assets (saves)
docker exec postgresql-consolidado pg_dump -U postgres -d romm --no-owner | gzip > "$TMP/romm/romm-db.sql.gz"
gzip -t "$TMP/romm/romm-db.sql.gz"
[ -s "$TMP/romm/romm-db.sql.gz" ] || { echo "$(date -Is) ERRO: romm-db.sql.gz vazio" >&2; exit 1; }
[ -f /mnt/backup/romm/config/config.yml ] && cp -a /mnt/backup/romm/config/config.yml "$TMP/romm/config.yml"
[ -d /mnt/backup/romm/assets ] && cp -a /mnt/backup/romm/assets "$TMP/romm/assets"

# Snapshot persistente do Valkey interno do RomM
docker exec romm valkey-check-rdb /redis-data/dump.rdb >/dev/null
docker cp romm:/redis-data/dump.rdb "$TMP/romm/valkey-dump.rdb"
test -s "$TMP/romm/valkey-dump.rdb"


# 4. Empacotamento atômico, validação e rotação (7 cópias)
ARQ="$DESTINO/apps-$(date +%F).tar.gz"
tar -czf "$ARQ.parcial" -C "$TMP" .
tar -tzf "$ARQ.parcial" >/dev/null
chmod 600 "$ARQ.parcial"
mv "$ARQ.parcial" "$ARQ"

ls -1t "$DESTINO"/apps-*.tar.gz | tail -n +$((MANTER + 1)) | xargs -r rm --
echo "$(date -Is) ok $(du -h "$ARQ" | cut -f1) $ARQ"
