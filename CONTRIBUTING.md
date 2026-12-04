# Como contribuir com o GAMBIARRA

Obrigado por querer ajudar. Contribuições em português ou inglês são bem-vindas: correções, novos serviços, melhorias nos scripts e na documentação.

## Antes de começar

1. Abra uma [issue](../../issues) descrevendo o bug ou a ideia, para evitarmos trabalho duplicado.
2. Faça um fork, crie uma branch (`feat/nome-curto` ou `fix/nome-curto`) e abra o Pull Request contra `main`.

## Regras do projeto

- **Nenhum dado pessoal ou segredo.** Não envie IPs reais, nomes de usuário, e-mails, domínios, tokens, chaves, senhas, `.env`, `users.yml` nem bancos de dados. Use os valores de exemplo do projeto (`192.168.1.x`, `usuario`, `SEU-BUCKET-GCS`).
- **Imagens Docker com versão fixa.** Evite `latest`. Se precisar usar, justifique no PR.
- **Sem acesso direto ao `docker.sock`.** Serviços que precisam do Docker usam o `docker-socket-proxy`.
- **Bancos de dados** entram na rede `db-net` e não publicam porta.
- **Scripts** devem usar `set -euo pipefail` (bash), passar no `shellcheck` e nunca rodar ações destrutivas sem confirmação.
- **ROMs e BIOS:** não envie nem referencie links para arquivos protegidos por direitos autorais.

## Testando suas mudanças

```bash
# Scripts shell
shellcheck scripts/*.sh scripts/gambiarra-firewall
bash -n scripts/backup-apps.sh

# Composes (as variáveis ausentes geram só avisos)
for f in composes/*/docker-compose.yml; do docker compose -f "$f" config --quiet; done
```

A mesma verificação roda automaticamente em cada Pull Request.

## Estilo de commit

Mensagens curtas no formato `tipo: resumo` (`feat`, `fix`, `docs`, `chore`), por exemplo `fix(backup): validar dump antes de gravar`.

## Licença

Ao contribuir, você concorda que sua contribuição será licenciada sob a [MIT](LICENSE).
