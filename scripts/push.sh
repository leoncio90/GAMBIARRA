#!/usr/bin/env bash
# Envia um pulso de sucesso para um monitor "Push" do Uptime Kuma.
# Uso no crontab: <comando> && /home/usuario/scripts/push.sh <nome>
# As URLs ficam em /home/usuario/scripts/push.env (permissão 600), uma por nome:
#   PUSH_APPS, PUSH_OFFSITE (um por rotina de backup)
# Usar http://127.0.0.1:3400/api/push/<token> (o firewall não filtra o próprio servidor).
# Sem URL configurada, sai em silêncio: o backup nunca falha por causa do pulso.
set -u
NOME=$(printf '%s' "${1:?uso: push.sh <nome>}" | tr '[:lower:]-' '[:upper:]_')
ENV_FILE=/home/usuario/scripts/push.env
[ -f "$ENV_FILE" ] || exit 0
# shellcheck disable=SC1090
. "$ENV_FILE"
VAR="PUSH_$NOME"
URL="${!VAR:-}"
[ -n "$URL" ] || exit 0
curl -fsS -m 15 --retry 3 --get "$URL" --data-urlencode "status=up" --data-urlencode "msg=OK" >/dev/null \
  || echo "$(date -Is) AVISO: pulso $NOME não chegou ao Uptime Kuma" >&2
exit 0
