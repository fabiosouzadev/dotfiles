# Domain Pitfalls

**Domain:** hardening de dotfiles chezmoi públicos multi-plataforma + VPS pessoal self-hosted
**Researched:** 2026-12-10

## Critical Pitfalls

### Pitfall 1: Trancar o acesso à VPS ao mexer na rede
**What goes wrong:** reduzir a security list ou mudar portas e perder SSH e Tailscale.
**Why it happens:** várias camadas (security list, Docker, Caddy, tailscaled) mudam sem volta testada.
**Consequences:** VPS inacessível; recuperação só pelo console da Oracle.
**Prevention:** registrar as regras atuais e o caminho de volta (console serial / Cloud Shell da Oracle) antes; manter uma sessão SSH aberta; uma camada por vez; a security list por último, pelo usuário.
**Detection:** scan externo e teste pela tailnet depois de cada passo.
**Front:** Rede (primeiro item).

### Pitfall 2: Portas publicadas pelo Docker ignoram o `ufw`
**What goes wrong:** confiar no `ufw` enquanto o Docker publica portas por iptables próprios.
**Prevention:** só 80/443 em todas as interfaces; o resto em `127.0.0.1:` ou `<IP_TS>:`; conferir com `ss -tlnp` e scan externo.
**Detection:** `docker ps` mostrando `0.0.0.0:<porta>`.
**Front:** Rede.

### Pitfall 3: Bind no IP do Tailscale antes de o tailscaled subir
**What goes wrong:** depois de um reboot, o Docker/Caddy tenta usar `100.x` antes de a interface `tailscale0` existir; o container não sobe ou o site não escuta ("cannot assign requested address").
**Prevention:** escolher na fase entre `net.ipv4.ip_nonlocal_bind=1`, ordenar o Docker depois do `tailscaled` (drop-in `After=`) ou bind só dentro do Caddy com reload; testar com reboot real.
**Detection:** painéis fora do ar depois de reboot; logs do Caddy.
**Front:** Rede (research flag).

### Pitfall 4: Certificado `*.ts.net` sem pré-requisitos
**What goes wrong:** o Caddy não obtém o certificado porque MagicDNS/"HTTPS Certificates" estão desligados na tailnet ou o container não alcança `/var/run/tailscale/tailscaled.sock`.
**Prevention:** ligar MagicDNS e HTTPS no admin (passo manual); montar o socket; testar de um dispositivo da tailnet. Saber que o nome `*.ts.net` aparece nos logs públicos de Certificate Transparency.
**Front:** Rede.

### Pitfall 5: Migrar clientes quebra máquinas sem Tailscale
**What goes wrong:** laptops de trabalho sem Tailscale perdem o OmniRoute/Hindsight se a URL virar ts.net.
**Prevention:** APIs dos clientes públicas em HTTPS (D-01); só painéis na tailnet; trocar URLs via variáveis antes de fechar os listeners HTTP; manter as duas rotas na transição.
**Front:** Rede.

### Pitfall 6: Reescrever o histórico não desfaz o vazamento
**What goes wrong:** clones, forks, caches (commits órfãos acessíveis por SHA), o mirror e o source dir do chezmoi em cada máquina guardam o histórico antigo.
**Prevention:** revogar antes; filter-repo em clone novo (`--sensitive-data-removal` + `--replace-text`); force-push no Codeberg com confirmação; conferir o mirror do GitHub; re-clonar (ou `git fetch` + `git reset --hard origin/main`) em todas as máquinas, inclusive a VPS e a estação do Itaú; pedir limpeza de cache ao suporte se preciso.
**Detection:** `gitleaks git` no histórico novo; busca pelo trecho antigo (sem exibir) nos remotos.
**Front:** Segredos.

### Pitfall 7: A reescrita invalida os SHAs citados em `.planning/` e `docs/`
**What goes wrong:** `PROJECT.md`, `CONCERNS.md` e `docs/` citam `ab483ce`, `5e58d4a` etc.
**Prevention:** reescrever cedo; guardar o `commit-map` do filter-repo fora do repo; atualizar referências ou citar por mensagem/data.
**Front:** Segredos.

### Pitfall 8: Máquina recebe arquivo que sua chave não abre → apply aborta
**What goes wrong:** com chaves por zona, `chezmoi apply` falha num `encrypted_*` ou num template com `include ... | decrypt` sem a chave da zona.
**Prevention:** allow-list e recipients derivados do mesmo mapa caminho→zona; CI por perfil lista os alvos cifrados recebidos e compara com a zona.
**Detection:** CI por perfil; `chezmoi apply --dry-run` na máquina.
**Front:** Segredos.

### Pitfall 9: `add --encrypt`, `re-add` e `edit` usam os recipients do config local
**What goes wrong:** editar um arquivo da zona VPS numa máquina pessoal recriptografa com os recipients locais — some a chave da zona ou entram chaves indevidas.
**Prevention:** recipients do config coerentes por perfil; helper de recriptografia como caminho oficial; CI confere os key IDs de cada `.asc` com `gpg --list-packets` (sem decifrar).
**Front:** Segredos.

### Pitfall 10: Restore nunca testado / senha perdida
**What goes wrong:** backup existe, mas o restore falha ou a senha do restic (ou a chave mestra) se perdeu.
**Prevention:** restore em diretório temporário + Postgres descartável, repetido periodicamente; senha do restic cifrada para a zona VPS e guardada offline junto da chave mestra; recuperação testada numa máquina limpa.
**Front:** Backup / Segredos.

## Moderate Pitfalls

### Pitfall 1: Runners do Codeberg limitados
**What goes wrong:** Actions hospedadas são "limitadas" e vêm desligadas por padrão; o CI pode parar sem aviso.
**Prevention:** reativar Actions; plano B no GitHub Actions do mirror; monitorar a última execução.

### Pitfall 2: CI ou planejamento somem num commit sem relação
**What goes wrong:** como no `ab483ce`, um `git add` amplo leva deleções junto.
**Prevention:** guarda no CI para `ci/`, `.forgejo/`, `AGENTS.md`, `.planning/`; helpers sem `git add .`; olhar `git show --stat` antes do push.

### Pitfall 3: gitleaks com falso positivo em `.asc`
**What goes wrong:** PGP armored parece segredo de alta entropia; o hábito vira `--no-verify`.
**Prevention:** allowlist por caminho (`encrypted_*.asc`, `*.age`) no `.gitleaks.toml`.

### Pitfall 4: Rate limit da API do GitHub no IP corporativo
**What goes wrong:** verificado em 2026-12-10: o limite anônimo, compartilhado pelo IP de saída, estoura. Afeta o `github_latest_tag` (bug 1, que ainda faz `return 0`) e scripts que consultam a API.
**Prevention:** `return 1` na falha; `GITHUB_TOKEN`; redirects `releases/latest`.

### Pitfall 5: B2 com versões ocultas e custo de transações
**What goes wrong:** pela API S3, o restic só "esconde" arquivos; espaço e cota somem; `restic check --read-data` frequente baixa tudo.
**Prevention:** lifecycle "Keep only the last version"; `check` com subconjunto (`--read-data-subset`).

### Pitfall 6: Copiar volume em vez de dump
**What goes wrong:** volumes de bancos/SQLite copiados em execução saem inconsistentes.
**Prevention:** `pg_dumpall`, snapshot do Qdrant; para SQLite (Open WebUI, Uptime Kuma), backup do próprio app ou parada curta.

### Pitfall 7: CRLF em checkouts no Windows
**What goes wrong:** ferramentas no Windows gravam CRLF na cópia de trabalho (aconteceu nesta sessão) e o chezmoi aplica da cópia.
**Prevention:** `.gitattributes` (`eol=lf`), conferir `git ls-files --eol` (`w/lf`); checagem no CI.

### Pitfall 8: Proxy corporativo no Itaú
**What goes wrong:** gravações no Hindsight voltam 403 e chamadas externas falham por TLS interceptado — parece bug e não é.
**Prevention:** repetir de outra rede antes de investigar.

### Pitfall 9: `server_name` do Matrix
**What goes wrong:** trocar `fabiosouzadev.mywire.org` quebra a identidade dos usuários Matrix.
**Prevention:** manter esse domínio; só aliases podem sair.

### Pitfall 10: WebSocket do OmniRoute (20132)
**What goes wrong:** mudar URLs sem ajustar `LIVE_WS_ALLOWED_HOSTS`, `CORS_ORIGIN` e as base URLs.
**Prevention:** seguir quem usa a porta e ajustar as variáveis junto.

## Minor Pitfalls

### Pitfall 1: `docker compose config` e redes externas
**Prevention:** no CI, declarar `external: true` sem criar as redes.

### Pitfall 2: shellcheck em template cru
**Prevention:** rodar só nos scripts renderizados.

### Pitfall 3: Docs envelhecem no mesmo dia
**Prevention:** doc no mesmo commit; tabela de imagens gerada dos `image:` dos composes.

## Phase-Specific Warnings

| Phase Topic | Likely Pitfall | Mitigation |
|-------------|---------------|------------|
| Contenção de segredos | Reintroduzir segredo depois de limpar | gitleaks em pre-commit + CI antes da limpeza final |
| Reescrita do histórico | Clones/mirror/caches mantêm o antigo; SHAs citados quebram | Revogar antes; re-clone em todas as máquinas; atualizar referências |
| CI | Runner limitado; CI apagado de novo | Plano B GitHub Actions; guarda de arquivos críticos |
| Rede | Lockout; bind no IP do Tailscale no boot; clientes sem tailnet | Caminho de volta; teste com reboot; APIs públicas em HTTPS |
| Allow-list e chaves | Apply falha numa zona; recipients errados | Mapa caminho→zona único; CI por perfil; `gpg --list-packets` |
| Backup | Restore não testado; senha perdida; custo do B2 | Restore drill; senha offline; lifecycle |
| Bootstrap | Docker ausente no Ubuntu; ordem dos serviços | Repo oficial do Docker; checklist |
| Docs | Deriva | Doc no mesmo commit; tabelas geradas |

## Sources

- Caddy Automatic HTTPS (`.ts.net`), Codeberg docs (Actions, Woodpecker), restic docs (B2 via S3, lifecycle), git-filter-repo docs, chezmoi docs (recipients) — HIGH
- Observado nesta sessão: rate limit da API do GitHub no IP corporativo; CRLF gravado no Windows — HIGH
- Prática de domínio (ufw × Docker, bind no IP do Tailscale no boot, caches após reescrita) — MEDIUM
