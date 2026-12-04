#!/usr/bin/env bash
# Backup off-site diário para Google Cloud Storage via restic.
# Repositório: gs:SEU-BUCKET-GCS:/restic (projeto SEU-PROJETO-GCP).
# Envia o pacote local mais recente de apps (com romm-db),
# composes, .env, configs, scripts, crontab e o Servidor Drive (sem as ROMs).
# Snapshots agrupados por host+tag: o nome dos dumps muda todo dia, então o
# agrupamento padrão (host+paths) faria cada snapshot ser um grupo e a
# retenção nunca apagaria nada.
set -euo pipefail
umask 077
export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin

LOCK="/tmp/backup-offsite.lock"
exec 9>"$LOCK"
flock -n 9 || { echo "$(date -Is) ERRO: outro backup-offsite em andamento" >&2; exit 1; }

ENV_RESTIC="/home/usuario/.config/restic/env"
[ -f "$ENV_RESTIC" ] || { echo "$(date -Is) ERRO: $ENV_RESTIC não encontrado" >&2; exit 1; }
# shellcheck disable=SC1090
. "$ENV_RESTIC"

STAGE=$(mktemp -d)
trap 'rm -rf "$STAGE"' EXIT

latest() { ls -1t "$1"/$2 2>/dev/null | head -n 1 || true; }
APP_LAST=$(latest /mnt/backup/apps 'apps-*.tar.gz')

[ -n "$APP_LAST" ] || { echo "$(date -Is) ERRO: dump dos apps não encontrado" >&2; exit 1; }

CRON_DUMP="/home/usuario/scripts/crontab.current"
crontab -l > "$CRON_DUMP" 2>/dev/null || true
chmod 600 "$CRON_DUMP"

LISTA="$STAGE/files.txt"
: > "$LISTA"
for f in \
  "$APP_LAST" \
  /home/usuario/*/docker-compose.yml \
  /home/usuario/*/.env \
  /home/usuario/dozzle/data/users.yml \
  /home/usuario/homepage/config \
  /home/usuario/scripts \
  /usr/local/sbin/gambiarra-firewall \
  "/mnt/backup/Servidor Drive"
do
  [ -e "$f" ] && printf '%s\n' "$f" >> "$LISTA"
done

restic backup \
  --files-from "$LISTA" \
  --exclude='/home/usuario/homepage/config/logs' \
  --exclude='/home/usuario/scripts/*.log' \
  --exclude='/mnt/backup/Servidor Drive/RomM/library/roms' \
  --exclude='.DS_Store' \
  --exclude='Thumbs.db' \
  --tag gambiarra \
  --quiet

restic forget \
  --tag gambiarra \
  --group-by host,tags \
  --keep-daily 7 \
  --keep-weekly 4 \
  --keep-monthly 1 \
  --prune \
  --quiet

SNAP=$(restic snapshots --tag gambiarra --json | python3 -c "import sys,json; s=sorted(json.load(sys.stdin), key=lambda x: x['time']); print(f\"{s[-1]['short_id']} total={len(s)}\" if s else 'none')")
echo "$(date -Is) ok snapshot=$SNAP apps=$(basename "$APP_LAST")"
