#!/usr/bin/env bash
# Endurece o SSH (só chave, sem X11) e define o limite padrão de logs do Docker.
# Rodar uma vez no servidor: sudo bash ~/scripts/endurecer-ssh-docker.sh
# Não reinicia o Docker: o daemon.json vale a partir do próximo boot e só para
# contêineres criados depois disso. Os atuais recebem o limite pelo compose.
# Desfazer SSH: sudo rm /etc/ssh/sshd_config.d/10-endurecimento.conf && sudo systemctl reload ssh
set -euo pipefail
[ "$(id -u)" -eq 0 ] || { echo "Rode com sudo." >&2; exit 1; }

DROPIN=/etc/ssh/sshd_config.d/10-endurecimento.conf
cat > "$DROPIN" <<'CONF'
# Acesso só por chave (somente as chaves autorizadas). Root nunca entra.
PasswordAuthentication no
KbdInteractiveAuthentication no
PermitRootLogin no
X11Forwarding no
CONF
chmod 644 "$DROPIN"
sshd -t
systemctl reload ssh
echo "SSH: config válida e recarregada (sessões abertas continuam)."
sshd -T | grep -iE '^(passwordauthentication|kbdinteractiveauthentication|permitrootlogin|x11forwarding|pubkeyauthentication) '

DJ=/etc/docker/daemon.json
if [ -e "$DJ" ]; then
  cp "$DJ" "$DJ.bak-$(date +%F)"
  echo "AVISO: $DJ já existia; backup feito, não sobrescrito." >&2
else
  cat > "$DJ" <<'JSON'
{
  "log-driver": "json-file",
  "log-opts": { "max-size": "10m", "max-file": "3" }
}
JSON
  chmod 644 "$DJ"
  dockerd --validate --config-file "$DJ"
  echo "Docker: $DJ criado e válido (vale no próximo boot)."
fi

echo "Tamanho atual dos logs dos contêineres:"
for c in $(docker ps -q); do
  printf '%-26s %s\n' "$(docker inspect -f '{{.Name}}' "$c" | tr -d /)" "$(du -h "$(docker inspect -f '{{.LogPath}}' "$c")" | cut -f1)"
done
