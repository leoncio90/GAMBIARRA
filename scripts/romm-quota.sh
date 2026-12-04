#!/usr/bin/env bash
# Mede o espaço do RomM (biblioteca + dados + banco) e avisa perto do limite de 100 GB.
# Cron sugerido: 0 * * * * /home/usuario/scripts/romm-quota.sh
# Opcional: /home/usuario/scripts/romm-quota.env com KUMA_PUSH_URL="http://192.168.1.10:3400/api/push/<token>"
set -u

LIMIT_GB=100
WARN_GB=80
LOG=/home/usuario/scripts/romm-quota.log
ENV_FILE=/home/usuario/scripts/romm-quota.env
LIB="/mnt/backup/Servidor Drive/RomM"
DATA=/mnt/backup/romm

# shellcheck disable=SC1090
[ -f "$ENV_FILE" ] && . "$ENV_FILE"

bytes() { k=$(du -sk "$1" 2>/dev/null | cut -f1); echo $(( ${k:-0} * 1024 )); }
lib=$(bytes "$LIB");  lib=${lib:-0}
data=$(bytes "$DATA"); data=${data:-0}
db=$(docker system df -v --format '{{json .Volumes}}' 2>/dev/null \
     | python3 -c 'import sys,json,re
try:
    v=json.load(sys.stdin)
    for x in v:
        if x["Name"]=="romm_romm_pgdata":
            s=x["Size"]; n=float(re.match(r"[\d.]+",s).group()); u=s[len(re.match(r"[\d.]+",s).group()):].upper()
            print(int(n*{"B":1,"KB":1e3,"MB":1e6,"GB":1e9}.get(u,1)))
except Exception:
    print(0)')
db=${db:-0}

total=$((lib + data + db))
gb=$(python3 -c "print(round($total/1024**3,2))")
status=up; level=OK
if python3 -c "import sys; sys.exit(0 if $total >= $LIMIT_GB*1024**3 else 1)"; then status=down; level=LIMITE
elif python3 -c "import sys; sys.exit(0 if $total >= $WARN_GB*1024**3 else 1)"; then status=down; level=AVISO; fi

msg="RomM ${gb}GB de ${LIMIT_GB}GB (${level})"
echo "$(date '+%F %T') $msg lib=$lib data=$data db=$db" >> "$LOG"

if [ -n "${KUMA_PUSH_URL:-}" ]; then
  curl -fsS -m 10 --get "$KUMA_PUSH_URL" \
    --data-urlencode "status=$status" --data-urlencode "msg=$msg" \
    --data-urlencode "ping=$((total / 1048576))" >/dev/null || true
fi
[ "$status" = up ]
