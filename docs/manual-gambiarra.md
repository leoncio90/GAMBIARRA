# Manual do GAMBIARRA

> **G**erenciador **A**utomatizado de **M**onitoramento, **B**ackups, **I**nfra, **A**utomação, **R**edes e **R**otinas **A**dministrativas.

Guia de operação, acesso, manutenção e recuperação de um servidor doméstico com Ubuntu e Docker. Os endereços usam a rede de exemplo `192.168.1.0/24`: troque pelos da sua rede.

Para montar tudo do zero, comece pelo [guia de montagem](montagem-do-zero.md).

---

## 1. Visão geral

| Item | Exemplo usado neste projeto |
|---|---|
| **Servidor** | `192.168.1.10`, IP fixo por reserva DHCP no roteador |
| **Sistema operacional** | Ubuntu Server LTS, sem interface gráfica |
| **Acesso remoto** | SSH por chave, alias `GAMBIARRA` no `~/.ssh/config` do cliente |
| **Armazenamento** | SSD para o sistema e imagens Docker; HD separado em `/mnt/backup` (com `nofail` no `fstab`) para dados, arquivos compartilhados e backups |
| **Container runtime** | Docker Engine e Docker Compose v2 |

Exemplo de alias SSH (no computador cliente):

```text
Host GAMBIARRA
    HostName 192.168.1.10
    User usuario
```

---

## 2. Mapa de serviços e portas

O Docker contorna o `ufw` ao publicar portas. Por isso o projeto traz `scripts/gambiarra-firewall`, que aplica regras em `iptables` (`DOCKER-USER` e `INPUT`) e `ip6tables`, limitando os painéis a clientes autorizados.

| Serviço | Porta | Acesso sugerido | Uso |
|---|---|---|---|
| AdGuard Home (DNS) | `53` | Toda a rede | DNS com bloqueio de anúncios |
| AdGuard Home (painel) | `3000` | Clientes autorizados | Consultas, listas e clientes |
| n8n | `5678` | Clientes autorizados | Automações |
| RomM | `3300` | Toda a rede | Biblioteca de jogos retrô |
| Uptime Kuma | `3400` | Clientes autorizados | Disponibilidade e alertas |
| Beszel | `3500` | Clientes autorizados | Métricas de CPU, RAM, disco e temperatura |
| Dozzle | `3600` | Clientes autorizados | Logs dos contêineres ao vivo |
| Homepage | `3700` | Toda a rede | Painel inicial com atalhos |
| CloudBeaver | `3800` | Clientes autorizados | Consulta web a bancos de dados |
| SSH / Samba | `22` / `139`, `445` | Clientes autorizados | Administração e arquivos |

Bancos PostgreSQL não publicam porta: ficam na rede Docker `db-net`.

---

## 3. Arquivos compartilhados (Samba)

Os arquivos ficam no HD, em `/mnt/backup/Servidor Drive`, e são acessados pela rede:

- **Windows:** `\\192.168.1.10\Servidor Drive`, com usuário e senha do Samba (`smbpasswd`, separada da senha do Linux).
- **macOS:** Finder, `Cmd+K`, `smb://192.168.1.10/Servidor%20Drive`.

---

## 4. AdGuard Home

- O roteador entrega por DHCP o IP do servidor como DNS primário e um DNS público como secundário. Se o servidor desligar, a internet continua funcionando.
- Use upstreams DoH (por exemplo Cloudflare e Quad9), DNSSEC e cache otimista.
- Para liberar um site quebrado: painel na porta `3000`, **Registro de consultas**, filtrar pelo domínio e **Desbloquear**.
- Limitação: não remove anúncios servidos no mesmo domínio do vídeo e não afeta aparelhos com DNS fixo embutido.

---

## 5. RomM

- Acesso na porta `3300`. Compose em `composes/romm`, com PostgreSQL externo na rede `db-net`.
- ROMs em `<biblioteca>/roms/<plataforma>` e BIOS em `<biblioteca>/bios/<plataforma>`. Depois, **Escanear biblioteca**.
- `scripts/validar-bios-romm.ps1` confere nome, tamanho e hash dos arquivos de BIOS.
- `scripts/romm-quota.sh` mede o espaço usado e avisa perto do limite configurado (padrão: 100 GB, aviso aos 80 GB).
- Você precisa fornecer suas próprias ROMs e BIOS. Este projeto não inclui nenhuma.

---

## 6. Observabilidade e bancos

- **Uptime Kuma:** monitores HTTP, DNS, TCP e Docker. Use monitores do tipo *Push* para saber se os backups rodaram (veja `scripts/push.sh`). Mantenha também um vigia externo, porque se o servidor cair o Kuma cai junto.
- **Beszel:** hub na porta `3500` e agente em rede `host`. Configure alertas de temperatura, disco e memória.
- **Dozzle:** logs ao vivo com autenticação simples (`data/users.yml`, permissão `600`).
- **CloudBeaver:** acesso anônimo desativado, conexões somente leitura pela rede `db-net`.
- **Docker Socket Proxy:** entrega ao Dozzle, Uptime Kuma e Beszel só as chamadas de leitura do Docker, em `127.0.0.1:2375`. Nenhum serviço monta `docker.sock` diretamente.

---

## 7. Backups

Rotina diária de exemplo, no `crontab` do usuário:

| Horário | Script | Destino | O que salva |
|---|---|---|---|
| 03:45 | `scripts/backup-apps.sh` | `/mnt/backup/apps/apps-AAAA-MM-DD.tar.gz` (`600`, 7 cópias) | SQLite com `integrity_check` (Uptime Kuma, Beszel), chave do Beszel, `users.yml` do Dozzle, `pg_dump` do RomM, `config.yml`, saves e snapshot do Valkey |
| 04:20 | `scripts/backup-offsite.sh` | Google Cloud Storage via `restic` (`7d`/`4w`/`1m`) | Pacote de apps, composes, `.env`, configs, scripts, `crontab` e arquivos compartilhados (sem as ROMs) |

Cada linha do `crontab` pode terminar com `&& /home/usuario/scripts/push.sh <nome>`: só quando o backup termina bem, o pulso chega ao monitor *Push* do Uptime Kuma. As URLs ficam em `push.env` (`600`).

> **Recuperação off-site:** os backups no bucket são criptografados com a senha do `restic` e autenticados por uma Service Account. Guarde cópia dessa senha e da chave **fora do servidor**: sem elas não há restauração.

Antes de usar, edite em cada script o usuário, os caminhos, o bucket (`SEU-BUCKET-GCS`) e o projeto (`SEU-PROJETO-GCP`).

### Discos e atualizações

- `smartmontools` com testes curtos e longos agendados e alerta por push (ntfy, por exemplo).
- `unattended-upgrades` para atualizações de segurança.
- Reinício mensal só quando `/run/reboot-required` existir, em janela fixa, sem `apt` nem backup em andamento e com todos os contêineres esperados saudáveis.

---

## 8. Emergência e restauração

```bash
# 1. Conectar e conferir saúde geral
ssh GAMBIARRA
docker ps --format "table {{.Names}}\t{{.Status}}"

# 2. Ver logs de backup e snapshots na nuvem
tail -n 20 ~/scripts/backup-apps.log ~/scripts/backup-offsite.log
. ~/.config/restic/env && restic snapshots && restic stats

# 3. Restaurar um arquivo específico do backup off-site
. ~/.config/restic/env
restic restore latest --target /tmp/restore --include /home/usuario/romm/.env

# 4. Restaurar o banco do RomM a partir de um backup local
tar -xzf /mnt/backup/apps/apps-AAAA-MM-DD.tar.gz -C /tmp ./romm/romm-db.sql.gz
gunzip -c /tmp/romm/romm-db.sql.gz | docker exec -i postgresql-consolidado psql -U postgres -d romm -v ON_ERROR_STOP=1
```

---

## 9. Segurança

- Nunca versione `.env`, tokens, chaves, `users.yml` ou bancos (o `.gitignore` bloqueia).
- SSH só por chave: `scripts/endurecer-ssh-docker.sh` aplica a configuração e limita o tamanho dos logs do Docker.
- Painéis administrativos nunca são redirecionados no roteador.
- Fixe versões de imagens Docker em vez de `latest` sempre que possível.
