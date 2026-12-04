# Montando o GAMBIARRA do zero

Monte em etapas e faça o teste indicado antes de seguir. Use um computador separado para aprender ou recuperar. Mantenha o servidor atual ligado até testar o substituto, dê ao novo um IP diferente e deixe agendamentos e integrações de produção desligados durante a montagem.

## 1. Conceitos

- **Servidor** é o computador que fica ligado. **IP** é o endereço dele na rede e **porta** identifica o sistema: em `http://192.168.1.10:3600`, a porta 3600 leva ao Dozzle.
- **Docker** executa aplicativos em contêineres. **Compose** lê um arquivo que diz qual aplicativo iniciar, quais portas usar e onde guardar os dados.
- **Volume** ou **pasta montada** guarda dados fora do contêiner, para trocar o contêiner sem perder nada. **Backup** é uma cópia que você consegue restaurar.
- **Segredos** (senhas, tokens, chaves) ficam em arquivos privados (`.env`, permissão `600`) e em um cofre de senhas. Nunca vão para o Git.

## 2. Ubuntu, rede e disco

1. Instale o Ubuntu Server LTS no SSD. Confira o disco pelo tamanho e modelo antes de confirmar: a seleção errada apaga arquivos.
2. No roteador, reserve o IP do servidor por DHCP. Nos exemplos, troque `IP_DO_SERVIDOR` pelo seu IP e `usuario` pelo seu usuário.
3. Instale os componentes básicos, uma linha por vez:

```bash
sudo apt update
sudo apt install openssh-server git docker.io docker-compose-v2 samba curl dnsutils smartmontools
sudo systemctl enable --now docker
ip -br addr
sudo docker version
sudo docker compose version
```

Para o acesso remoto, gere uma chave com `ssh-keygen -t ed25519` no cliente e copie o conteúdo do `.pub` para `~/.ssh/authorized_keys` no servidor (diretório `700`, arquivo `600`). Teste `ssh usuario@IP_DO_SERVIDOR` antes de fechar o terminal físico. [Documentação do OpenSSH no Ubuntu](https://ubuntu.com/server/docs/how-to/security/openssh-server/)

Veja os discos com `lsblk -f`, anote o UUID da partição de dados e crie o ponto de montagem com `sudo mkdir -p /mnt/backup`. Acrescente ao `/etc/fstab` (com `sudoedit /etc/fstab`):

```text
UUID=UUID_DO_HD /mnt/backup ext4 defaults,nofail 0 2
```

Rode `sudo findmnt --verify`, `sudo mount /mnt/backup` e `findmnt --mountpoint /mnt/backup`. Confirme a montagem sempre antes de gravar backups: com o HD desmontado, gravar em `/mnt/backup` pode encher o SSD.

### SSD ou HD?

**Dados persistentes ficam sempre no HD.** O SSD guarda o Ubuntu, o Docker e os arquivos de execução.

| O que guardar | Onde | Por quê |
|---|---|---|
| Ubuntu, Docker e arquivos de execução | SSD | Carregam muitos arquivos para iniciar |
| Bancos de dados e dados persistentes | HD | Precisam sobreviver a reinícios e à troca de contêiner |
| Biblioteca de jogos e arquivos compartilhados | HD | Ocupam muito espaço |
| Backups locais | HD | Precisam de capacidade; a cópia externa protege contra a perda do servidor |

Uma instância PostgreSQL pode servir vários bancos. Ao dimensionar o volume, conte também índices, WAL e espaço de trabalho, e monitore o uso.

Antes de mudar uma pasta de disco: confira o que está montado com `findmnt` e `docker inspect --format '{{range .Mounts}}{{println .Source .Destination}}{{end}}' NOME_DO_CONTEINER`, faça backup, pare o serviço que escreve na pasta, copie preservando dono e permissões e ajuste o Compose. Guarde a origem até validar a cópia.

## 3. Baixe o projeto e crie as redes Docker

```bash
git clone https://github.com/leoncio90/GAMBIARRA.git ~/GAMBIARRA
sudo docker network inspect db-net >/dev/null 2>&1 || sudo docker network create db-net
sudo docker network inspect socket-proxy >/dev/null 2>&1 || sudo docker network create socket-proxy
```

`db-net` permite que o CloudBeaver fale com os bancos sem abrir a porta 5432 na rede da casa. `socket-proxy` conecta as ferramentas que precisam consultar o Docker.

Para iniciar um serviço, entre na pasta do Compose dele e execute:

```bash
sudo docker compose config --quiet
sudo docker compose up -d
sudo docker compose ps
```

O primeiro comando valida o arquivo sem imprimir segredos. O terceiro deve mostrar `Up` ou `running`. Se aparecer `Exited` ou `Restarting`, rode `sudo docker compose logs --tail 40` e resolva o primeiro erro. Os logs podem conter dados privados: leia no seu terminal. [Documentação do Docker Compose](https://docs.docker.com/compose/gettingstarted/)

## 4. Serviços, na ordem

### Docker Socket Proxy

Em `~/GAMBIARRA/composes/docker-socket-proxy`, rode os três comandos acima. Ele entrega ao Dozzle, Uptime Kuma e Beszel só as informações de leitura do Docker. Teste com `curl --fail http://127.0.0.1:2375/_ping`; o esperado é `OK`, com a porta presa em `127.0.0.1`.

### Samba

Crie a pasta com `sudo install -d -o "$(id -un)" -g "$(id -gn)" -m 0770 '/mnt/backup/Servidor Drive'` e acrescente a `/etc/samba/smb.conf`:

```ini
[Servidor Drive]
    path = /mnt/backup/Servidor Drive
    browseable = yes
    read only = no
    guest ok = no
    valid users = usuario
```

Crie a senha com `sudo smbpasswd -a usuario`, valide com `testparm -s` e reinicie com `sudo systemctl restart smbd`. No Windows, abra `\\IP_DO_SERVIDOR\Servidor Drive`; no Mac, `smb://IP_DO_SERVIDOR/Servidor%20Drive`. [Documentação do Samba no Ubuntu](https://ubuntu.com/server/docs/how-to/samba/file-server/)

### AdGuard Home

O AdGuard traduz nomes de sites em endereços e bloqueia domínios das listas de filtragem. Use a imagem `adguard/adguardhome`, monte `./conf:/opt/adguardhome/conf` e `./work:/opt/adguardhome/work` e publique `IP_DO_SERVIDOR:53:53/tcp`, `IP_DO_SERVIDOR:53:53/udp` e `IP_DO_SERVIDOR:3000:3000/tcp`. No assistente inicial, escolha a porta 3000 para administração e a 53 para DNS.

Teste com `dig @IP_DO_SERVIDOR example.org` e `dig +tcp @IP_DO_SERVIDOR example.org`. Configure um único aparelho para usar o DNS novo; só depois de testar a navegação nele altere o DNS entregue pelo DHCP do roteador. Se a navegação parar, devolva o DNS anterior ao roteador.

### RomM e seu PostgreSQL

Prepare `/mnt/backup/romm/{resources,redis,assets,config}` e a pasta da biblioteca. Copie `composes/romm/config.yml` para `/mnt/backup/romm/config/config.yml`. Em `composes/romm`, crie um `.env` privado com `DB_PASSWD` e `ROMM_AUTH_SECRET_KEY` (um valor diferente para cada, gerado com `openssl rand -hex 32`). Inicie, abra a porta 3300, crie a primeira conta e escaneie uma biblioteca de teste. Confirme o Valkey com `sudo docker exec romm valkey-cli ping` (esperado: `PONG`). As portas 5432 e 6379 são internas.

### Uptime Kuma

Em `composes/uptime-kuma`, inicie e crie o usuário no primeiro acesso à porta 3400. Crie um monitor HTTP para um serviço que já funciona, depois DNS, Samba e os demais. Para monitorar contêineres, use o Docker Socket Proxy. Configure uma notificação de teste e confirme que ela chega.

### Beszel e Beszel Agent

O **Agent** coleta CPU, memória, disco e contêineres; o **Beszel** recebe e desenha os gráficos. Em `composes/beszel`, prepare `/mnt/backup/apps/.beszel-disco`, inicie só o painel (`sudo docker compose up -d beszel`), abra a porta 3500, crie a conta e adicione um sistema seguindo o que o painel mostrar. Preencha `BESZEL_KEY` e `BESZEL_TOKEN` em um `.env` privado e suba o agente. O teste é ver um gráfico com dados recentes.

### Dozzle

Em `composes/dozzle`, gere o `data/users.yml` com o comando `generate` da mesma imagem do Compose (`sudo docker run --rm amir20/dozzle:<versão> generate --help` mostra as opções), em sessão privada e com `umask 077`. Inicie, abra a porta 3600, entre e selecione um contêiner. [Documentação do Dozzle](https://dozzle.dev/guide/authentication)

### CloudBeaver

Em `composes/cloudbeaver`, prepare `/mnt/backup/cloudbeaver/workspace`, abra a porta 3800 e configure o administrador. Desative o acesso anônimo. Para cada conexão use o nome Docker do banco, a porta 5432 e um usuário somente leitura; teste com `SELECT 1;`. O painel e cada banco precisam estar na rede `db-net`.

### Homepage

Em `composes/homepage`, ajuste `HOMEPAGE_ALLOWED_HOSTS` para `IP_DO_SERVIDOR:3700`, crie os atalhos em `config/services.yaml` e abra a porta 3700 de outro aparelho. A Homepage só organiza atalhos: cada aplicativo mantém seu próprio login. [Documentação da Homepage](https://gethomepage.dev/installation/docker/)

## 5. Controle de acesso

Mantenha monitor e teclado conectados enquanto ajusta o firewall. Antes de usar `scripts/gambiarra-firewall`, confira os nomes das interfaces com `ip -br addr` e edite `ALLOWED`, `ADM_ALLOWED`, `SVC_ALLOWED` e as interfaces (`wlo1`, `enp1s0` no exemplo). **Uma lista errada pode bloquear o SSH.** Valide com `sh -n`, confirme que a cadeia `DOCKER-USER` existe e crie uma unidade systemd que aplique o script a cada boot. Teste de um aparelho permitido (painel abre e pede login) e de outro (painel inacessível), inclusive por IPv6 se sua rede usar. Não redirecione portas administrativas no roteador.

## 6. Backups e restauração

Guarde uma cópia local no HD e uma cópia externa criptografada. Leia `scripts/backup-apps.sh`, `scripts/backup-offsite.sh` e `scripts/push.sh` e adapte usuário, caminhos, destino do `restic` e conta da nuvem. Guarde a senha do `restic` e as credenciais da nuvem em lugar separado do servidor.

Rode cada rotina manualmente uma vez e confira código de saída, data e tamanho. Liste o snapshot externo e restaure um arquivo numa pasta de teste. Para os bancos, restaure um dump num PostgreSQL isolado e confira com consultas de leitura. Só depois cadastre o `cron`, com um log por rotina. Os avisos de backup dependem dos monitores *Push* do Uptime Kuma.

## 7. Checklist antes de trocar de servidor

1. Reinicie o servidor de teste e confirme SSH, HD montado, Docker e contêineres saudáveis.
2. Teste DNS em um aparelho, Samba com um arquivo de exemplo e o login de cada painel, de um aparelho autorizado e de outro comum.
3. Veja o Beszel exibir métricas, o Dozzle exibir logs e o Uptime Kuma registrar uma checagem.
4. Restaure dados de exemplo e confirme uma cópia externa. Confira quem tem os segredos necessários para recuperar bancos e `restic`.
5. Na troca, evite dois servidores com o mesmo IP ou dois conjuntos de automações ativos. Se falhar, devolva o DNS e a reserva do roteador ao servidor antigo.
