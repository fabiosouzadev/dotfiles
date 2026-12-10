# Architecture Patterns

**Domain:** hardening de dotfiles chezmoi públicos multi-plataforma + VPS pessoal self-hosted
**Researched:** 2026-12-10

## Recommended Architecture

```text
Internet ──:80/:443──► Caddy (container, edge-network) ── borda pública
                         sites HTTPS por hostname (*.fabiosouzadev.mywire.org + aliases):
                         APIs do OmniRoute / Hindsight / Hermes, Matrix, Open WebUI,
                         OpenKnowledge (só se tiver auth própria — D-02)

Tailnet ──WireGuard──► tailscaled (host) ── IP 100.x da VPS
                         └─► Caddy, sites com bind no IP 100.x ── borda da tailnet
                             https://<vps>.<tailnet>.ts.net:<porta>  (cert do tailscaled)
                             Dockge 5001, Hermes 9119, Hindsight 9999, OmniRoute 20128,
                             Qdrant 6333, Uptime Kuma 3001, noVNC do Camofox

docker.sock: Dockge (só tailnet, socket rw)  |  Uptime Kuma → socket-proxy (ro) → docker.sock

Estações (Claude Code, Codex, opencode, openclaude, Hindsight, Termux)
  └─ URLs renderizadas de home/.chezmoidata/vps/*.yaml (domínio, host, URLs de API)
```

### Component Boundaries

| Component | Responsibility | Communicates With |
|-----------|---------------|-------------------|
| Borda pública (Caddy :80/:443) | TLS público, roteamento por hostname | Containers via `edge-network` |
| Borda da tailnet (sites do Caddy com bind no IP do Tailscale) | Painéis administrativos | `tailscaled` (certificado), containers |
| `tailscaled` (host) | Identidade da VPS na tailnet, certificados `*.ts.net` | Caddy (socket montado), dispositivos da tailnet |
| socket-proxy | API Docker somente leitura | Uptime Kuma (rede interna) |
| Dados `home/.chezmoidata/vps/` | Domínio, host/IP, URLs públicas | Templates dos clientes, Caddyfile, Termux, `known_hosts` |
| Classificador `home/.chezmoi.yaml.tmpl` | Perfil e zona da máquina | Allow-list, templates |
| Mapa caminho→zona (novo) | Zona de cada arquivo cifrado e de cada template com `decrypt` | Allow-list, helper de recriptografia, CI |
| Allow-list `home/.chezmoiignore.tmpl` | O que cada perfil recebe | Source state |
| Chaves por zona | Mestra (offline), pessoal, VPS, Itaú | `gpg` de cada máquina |
| CI (Forgejo Actions) | Render por perfil, lint, compose, `caddy validate`, gitleaks, recipients, guarda de arquivos críticos | Repositório |
| Backup (systemd timer no host) | Dumps → restic → B2 (API S3) → retenção → push monitor | Postgres, Qdrant, volumes, B2, Uptime Kuma |
| Sync helpers | Exportar estado da VPS → `chezmoi add --encrypt` → commit só dos caminhos alterados | Repositório |

### Data Flow

1. **Requisição pública:** cliente → hostname HTTPS → Caddy (borda pública) → container na `edge-network`.
2. **Painel:** dispositivo da tailnet → `https://<vps>.<tailnet>.ts.net:<porta>` → IP 100.x → Caddy (site com bind no IP do Tailscale) → container. De fora da tailnet não há listener.
3. **Segredos por máquina:** `chezmoi init` classifica perfil/zona → `.chezmoiignore` remove o que a zona não recebe → o apply decifra só arquivos cifrados para a chave presente. Se a máquina receber um arquivo de outra zona, o apply aborta — por isso allow-list e recipients saem do mesmo mapa e o CI confere por perfil.
4. **CI:** push → render de cada perfil (dados falsos, decrypt simulado) → shellcheck → `docker compose config` → `caddy validate` → regressões nomeadas → gitleaks → recipients por zona → guarda de arquivos críticos.
5. **Backup:** timer → `pg_dumpall` (via `docker exec`) + snapshot do Qdrant (API) + cópia consistente dos volumes de apps → `restic backup` (repositório S3 no B2) → `restic forget --prune` → push monitor (sucesso/falha). **Restore:** `restic restore` em diretório temporário → Postgres descartável → conferência.
6. **Bootstrap:** Ubuntu limpo → `chezmoi init --apply` (perfil vps) → Docker (repo oficial) → `edge-network` → `tailscale up` (MagicDNS + HTTPS ligados no admin) → Dockge → stacks → timers → checklist manual (security list, DNS).

## Patterns to Follow

### Pattern 1: Fonte única dos dados da VPS
**What:** domínio, host e URLs vivem em `home/.chezmoidata/vps/`; clientes, Caddyfile, Termux e `known_hosts` leem a mesma chave.
**When:** antes de mudar qualquer URL de cliente (HYG-01 → NET-05/06 no ciclo 1).

### Pattern 2: Duas bordas no mesmo Caddy
**What:** sites públicos em `:443` em todas as interfaces; sites de painel com bind no IP do Tailscale, uma porta por painel.
**When:** fase de rede; mantém um Caddyfile só, validável no CI.

### Pattern 3: Mapa caminho→zona único
**What:** um arquivo versionado diz a zona de cada alvo cifrado; a allow-list e o helper de recriptografia derivam dele (ou o CI confere a coerência).
**When:** antes de criar as chaves novas.

### Pattern 4: Revogar → limpar → gitleaks → reescrever → verificar
**What:** ordem fixa na remoção de segredos.

### Pattern 5: Mudança de rede com volta
**What:** registrar o estado atual, aplicar uma camada, verificar de fora (scan) e de dentro (tailnet), só então a próxima; a security list por último.

### Pattern 6: Backup só conta com restore
**What:** o job reporta "ok" ao Uptime Kuma só ao terminar; restore de teste documentado e repetido.

## Anti-Patterns to Avoid

### Anti-Pattern 1: Bind em `0.0.0.0` "por enquanto"
**Why bad:** vira permanente e fura o `ufw`. **Instead:** `127.0.0.1:` ou `<IP_TS>:` desde a primeira versão.

### Anti-Pattern 2: Allow-list escrita à mão, separada dos recipients
**Why bad:** apply quebra numa zona ou segredo vaza para outra. **Instead:** Pattern 3 + checagem no CI.

### Anti-Pattern 3: `git add .` em helpers e aliases
**Why bad:** commita deleções e lixo (caso `ab483ce`). **Instead:** adicionar só os caminhos alterados.

### Anti-Pattern 4: Copiar volume de banco em execução como backup
**Why bad:** backup inconsistente. **Instead:** `pg_dumpall` e snapshot do Qdrant.

## Suggested Build Order

1. **Contenção de segredos no código:** cookie e token fora, gitleaks (pre-commit + config), `.gitignore`; o usuário invalida a sessão do LinkedIn e revoga as chaves antigas. Pequeno, risco ativo; prepara a reescrita.
2. **Reescrita do histórico logo em seguida:** filter-repo num clone novo, force-push com confirmação, mirror conferido, re-clone nas máquinas. Cedo, para que menos SHAs citados em `.planning/` e `docs/` fiquem órfãos.
3. **CI restaurado + guarda contra remoção + bug 1 (release helper):** rede de segurança para os refactors.
4. **Rede da VPS (core value):** registro da security list e caminho de volta → variáveis de domínio/IP → URLs HTTPS dos clientes e do Hindsight → socket proxy e painéis na tailnet → remover `http://:<porta>` → reduzir a security list (manual).
5. **Allow-list por perfil + `private_`:** reduz a exposição sem trocar chaves; testável no CI por perfil.
6. **Chaves por zona + chaves de API do Itaú + recuperação das chaves:** depende da allow-list.
7. **Backup + restore + alertas:** credenciais cifradas para a zona VPS (depende de 6); usa o socket proxy e os monitores da etapa 4.
8. **Bootstrap reproduzível:** consolida as decisões de rede (4) e de backup (7).
9. **Bugs restantes, versões fixas e higiene:** paralelizável, com o CI como gate.
10. **Docs:** regra contínua (doc no mesmo commit) + fechamento que substitui `docs/pontos-de-atencao.md`.

## Sources

- `.planning/codebase/ARCHITECTURE.md`, `.planning/PROJECT.md`, decisões D-01..D-10 do ciclo 1 (`ab483ce^`) — HIGH (fonte local)
- Caddy Automatic HTTPS (`.ts.net`), chezmoi encryption docs, restic docs — HIGH (ver STACK.md)
- Padrões de borda dupla e mapa de zonas — MEDIUM (síntese de prática comum; validar na pesquisa das fases)
