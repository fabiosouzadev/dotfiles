# Technology Stack

**Project:** Dotfiles Hardening, ciclo 2 (fabiosouzadev/dotfiles)
**Researched:** 2026-12-10
**Método:** pesquisa inline do orquestrador (os subagentes de pesquisa não concluíram neste ambiente). Versões conferidas em 2026-12-10 pelos redirects `https://github.com/<repo>/releases/latest` — a API do GitHub está com rate limit no IP de saída corporativo — e comportamentos conferidos na documentação oficial (ver Sources).

## Recommended Stack

### Rede da VPS (prioridade do ciclo)

| Technology | Version | Purpose | Why | Confidence |
|------------|---------|---------|-----|------------|
| Caddy (imagem oficial) | `caddy:2.11.9-alpine` (release v2.11.9) | Borda pública 80/443 e borda da tailnet no mesmo processo | Já em uso; trocar `caddy:alpine` por tag exata (M5). A doc oficial diz que domínios terminados em `.ts.net` não são gerenciados pelo Caddy: ele busca o certificado no handshake, no Tailscale local | HIGH |
| Tailscale (host) | v1.106.4 | Tailnet e certificados `*.ts.net` | Já instalado na VPS. Montar `/var/run/tailscale/tailscaled.sock` no container do Caddy atende o D-05 (sem build customizado, sem DNS-01, sem segredo novo). Exige MagicDNS e "HTTPS Certificates" ligados no admin da tailnet | HIGH (versão, comportamento do Caddy) / MEDIUM (socket no container: validar na fase) |
| Sites dos painéis com `bind <IP Tailscale>` | — | Painéis só na tailnet, uma porta por painel no nome `<vps>.<tailnet>.ts.net` | Mantém um Caddyfile só; portas do container publicadas como `<IP_TS>:<porta>:<porta>` ou o Caddy em modo de rede que enxergue `tailscale0` | MEDIUM — depende de o IP do Tailscale existir quando o container sobe (ver PITFALLS) |
| `lscr.io/linuxserver/socket-proxy` | `3.4.9-r0-ls109` | API Docker somente leitura para o Uptime Kuma | Fork mantido do `tecnativa/docker-socket-proxy` com as mesmas variáveis (`CONTAINERS=1`, `POST=0`, resto desligado); o Uptime Kuma aponta para `tcp://socket-proxy:2375` numa rede interna, sem porta no host | HIGH (versão) / MEDIUM (escolha) |

### CI

| Technology | Version | Purpose | Why | Confidence |
|------------|---------|---------|-----|------------|
| Forgejo Actions no Codeberg | — | CI a cada push | O CI do ciclo 1 (`.forgejo/workflows/validate.yml` + `ci/*.sh`) passou verde; restaurar de `ab483ce^` e reativar. A doc do Codeberg diz que Actions hospedadas existem "de forma limitada" e que Actions vêm desligadas por padrão no repositório | HIGH |
| GitHub Actions no mirror (plano B) | — | Rodar o mesmo CI se os runners do Codeberg sumirem | O mirror público no GitHub recebe todo push; Actions é grátis para repo público e não exige pedido de acesso (o Woodpecker do Codeberg exige onboarding manual) | MEDIUM |
| chezmoi | v2.75.0 | Render por perfil com dados falsos | Fixar o binário de release no CI | HIGH |
| shellcheck | v0.12.0 | Lint dos scripts renderizados | | HIGH |
| docker compose (plugin) | v5.8.1 | `docker compose config -q` nas 13 stacks + Dockge | | HIGH |
| `caddy validate` | 2.11.9 | Validar o `Caddyfile.tmpl` renderizado | Pega erro de site/bind antes da VPS | MEDIUM |
| gitleaks | v8.30.1 | Varredura de segredos (pre-commit + CI + histórico) | Padrão de mercado; `.gitleaks.toml` com allowlist por caminho para `encrypted_*.asc` e `*.age` | HIGH (versão) / MEDIUM (sintaxe exata da allowlist na v8.30) |

### Segredos por zona de confiança

| Technology | Version | Purpose | Why | Confidence |
|------------|---------|---------|-----|------------|
| chezmoi com GPG (`gpg.recipients`) | chezmoi v2.75.0 | Criptografia dos `encrypted_*.asc` | O chezmoi aceita `gpg.recipient` e `gpg.recipients` ([]string), e age com vários `recipients`/`identities` — mas é um método e um conjunto de recipients por config. Separação por zona = cada arquivo cifrado para {chave mestra offline + chave da zona}; cada máquina guarda só a chave da sua zona, e o `gpg --decrypt` funciona com qualquer recipient presente | HIGH (opções) / MEDIUM (padrão por arquivo) |
| Mapa caminho→zona (novo, versionado) | — | Fonte única para a allow-list do `.chezmoiignore.tmpl` e para os recipients de cada arquivo | Evita que a allow-list e os recipients divirjam (apply quebrado numa zona) | MEDIUM |
| Helper de recriptografia (novo script) | — | Recriptografar sem exibir texto | `chezmoi decrypt <arquivo> \| gpg --batch --armor --encrypt -r <mestra> -r <zona> > <arquivo>.new && mv <arquivo>.new <arquivo>`; recipients lidos do mapa; nunca imprime o conteúdo | MEDIUM |
| Manter GPG | — | — | GPG já cifra os 44 arquivos e assina commits; migrar para age não reduz o risco por si (Out of Scope) | MEDIUM |

### Reescrita do histórico

| Technology | Version | Purpose | Why | Confidence |
|------------|---------|---------|-----|------------|
| git-filter-repo | v2.47.0 | Remover os segredos do histórico | Tem `--replace-text` (troca valores por um marcador) e `--sensitive-data-removal` (modo próprio para remoção de dados sensíveis, que ajusta o tratamento de refs) | HIGH |
| Push mirror Codeberg → GitHub | — | Propagar a reescrita | O mirror empurra as refs do Codeberg; conferir no GitHub depois do force-push. Commits órfãos podem continuar acessíveis por SHA em caches/clones — por isso a revogação vem antes | MEDIUM |

### Backup e monitoramento

| Technology | Version | Purpose | Why | Confidence |
|------------|---------|---------|-----|------------|
| restic | v0.20.0 | Backup diário cifrado | Padrão para backup incremental com retenção (`restic forget --prune`) | HIGH |
| Backblaze B2 via **API S3-compatível** | — | Destino fora da Oracle | A doc do restic recomenda o endpoint S3 do B2 em vez do backend `b2:` (tratamento de erro da lib B2) e o lifecycle "Keep only the last version" no bucket, porque o backend S3 só "esconde" arquivos. 10 GB grátis | HIGH (recomendação) / MEDIUM (cotas de transação: confirmar na fase) |
| `pg_dumpall` via `docker exec` | Postgres 18 (pgvector) | Dump lógico consistente | Em vez de copiar o volume do banco rodando | HIGH |
| API de snapshot do Qdrant | Qdrant v1.20 | Snapshot completo (`POST /snapshots`) com a API key | Snapshot consistente para mandar ao restic | MEDIUM |
| systemd timer no host | — | Agendamento diário | `Persistent=true` cobre reboot; segue o padrão de units do repo | HIGH |
| Uptime Kuma | 2.5.13 (fixar a tag) | Alertas de disco/memória e do backup | Monitores "Push": um timer no host roda `df`/`free` e chama a URL de push (up/down conforme o limite); o job de backup reporta sucesso/falha do mesmo jeito | HIGH (versão) / MEDIUM (padrão) |

### Bootstrap da VPS

| Technology | Version | Purpose | Why | Confidence |
|------------|---------|---------|-----|------------|
| Docker Engine (repo apt oficial) + compose plugin | compose v5.8.1 | Base das stacks | Hoje o repo não instala Docker no Ubuntu; o repo oficial evita o `docker.io` defasado do Ubuntu | MEDIUM |
| `docker network inspect edge-network >/dev/null 2>&1 \|\| docker network create edge-network` | — | Rede externa idempotente | Nenhuma stack cria a `edge-network` hoje | HIGH |

## Alternatives Considered

| Category | Recommended | Alternative | Why Not |
|----------|-------------|-------------|---------|
| Painéis na tailnet | Caddy + certificado do tailscaled (D-05) | `tailscale serve` | Divide a borda em dois proxies e duas configs |
| Painéis na tailnet | Caddy + certificado do tailscaled | plugin `caddy-tailscale` | Exige build customizado do Caddy (contra o D-05) |
| Painéis na tailnet | Caddy + certificado do tailscaled | Sidecar Tailscale por serviço | N nós na tailnet, N estados para persistir |
| Socket proxy | linuxserver/socket-proxy | `wollomatic/socket-proxy` 1.14.0 | Mais restritivo (allowlist por regex), mais configuração; bom upgrade futuro |
| Socket proxy | linuxserver/socket-proxy | `tecnativa/docker-socket-proxy` v0.6.0 | Mesma API, manutenção menos frequente |
| CI | Forgejo Actions (Codeberg) | Woodpecker (`ci.codeberg.org`) | Onboarding manual por pedido |
| Backup | restic + B2 (API S3) | backend `b2:` do restic | A própria doc do restic desaconselha |
| Backup | restic + B2 | Object Storage da Oracle | Mesma conta da VPS (Out of Scope) |
| Segredos por zona | GPG multi-recipient por arquivo + allow-list | age | Migração dos 44 arquivos sem ganho de risco por si |
| Segredos por zona | GPG por zona | rbw/Bitwarden ou Vaultwarden | Exige cofre/servidor novo (stack nova, fora do escopo) |

## What NOT to use

- Tags flutuantes (`caddy:alpine`, `ollama/ollama:latest`, `louislam/uptime-kuma:2`) — M5.
- API do GitHub sem token em instaladores e no CI: o IP de saída corporativo já estoura o limite anônimo (verificado em 2026-12-10). Usar `GITHUB_TOKEN` ou os redirects `releases/latest`; o `github_latest_tag` usa a API e ainda faz `return 0` na falha (bug 1).
- `docker.sock` montado em container alcançável pela rede (Uptime Kuma) — usar o socket proxy.
- `basic_auth` no Caddy no lugar da tailnet para painéis (D-02).
- Backend `b2:` do restic.
- Reescrever o histórico antes de revogar o que vazou.

## Installation / pinning notes

- Imagens com tag exata no compose; considerar digest (`@sha256:`) para Caddy e socket proxy.
- No CI, baixar binários de release fixos (chezmoi 2.75.0, shellcheck 0.12.0, gitleaks 8.30.1) com checksum.
- `git filter-repo` roda num clone novo (`git clone --mirror`), nunca no source dir do chezmoi.
- Conferir os recipients de um `.asc` sem decifrar: `gpg --list-packets --batch <arquivo>` mostra os key IDs.

## Sources

- Caddy docs, Automatic HTTPS (`caddyserver/website`, `src/docs/markdown/automatic-https.md`): domínios `.ts.net` obtidos do Tailscale local no handshake — HIGH
- chezmoi docs: `user-guide/encryption/gpg.md`, `encryption/age.md` (várias identidades e recipients) e `reference/configuration-file/variables.md.yaml` (`gpg.recipients []string`) — HIGH
- git-filter-repo `Documentation/git-filter-repo.txt` (`--replace-text`, `--sensitive-data-removal`) — HIGH
- restic `doc/030_preparing_a_new_repo.rst` (aviso: usar a API S3 do B2; lifecycle "Keep only the last version") — HIGH
- Codeberg Documentation `content/ci/actions.md` (Actions hospedadas limitadas, desligadas por padrão) e `content/ci/index.md` (Woodpecker com onboarding manual) — HIGH
- Versões: redirects `github.com/<repo>/releases/latest` em 2026-12-10 (Caddy, Tailscale, socket proxies, restic, gitleaks, git-filter-repo, chezmoi, shellcheck, Uptime Kuma, docker compose) — HIGH
