# Project Research Summary

**Project:** Dotfiles Hardening, ciclo 2 (fabiosouzadev/dotfiles)
**Domain:** hardening de dotfiles chezmoi públicos multi-plataforma + VPS pessoal self-hosted (Docker Compose, Caddy, Tailscale)
**Researched:** 2026-12-10
**Confidence:** MEDIUM

## Executive Summary

O ciclo endurece um sistema que já funciona: o mapa de `.planning/codebase/` cobre o estado atual, e a pesquisa focou nas incógnitas que mudam a estrutura do roadmap. A abordagem recomendada mantém as ferramentas atuais: um Caddy com duas bordas (pública em 80/443 e da tailnet com certificado `*.ts.net` vindo do tailscaled, sem build customizado), GPG com recipients por zona em vez de migrar para age, restic para o B2 pela API S3, e o CI do ciclo 1 restaurado de `ab483ce^`. Também recomenda helpers pequenos e versionados: um mapa caminho→zona, a recriptografia sem exibir conteúdo e uma guarda contra remoção silenciosa.

Os maiores riscos são operacionais, não técnicos. O primeiro é trancar o acesso à VPS ao mexer na rede. O segundo é achar que reescrever o histórico desfaz um vazamento. O terceiro é quebrar o apply numa zona quando a allow-list e os recipients divergem. Todos se evitam com ordem: registrar o estado e o caminho de volta antes de mudar a rede, revogar antes de reescrever, e derivar allow-list e recipients de uma única fonte checada no CI.

Um achado do ambiente pesa no plano: o IP de saída corporativo estoura o rate limit anônimo da API do GitHub. Isso confirma o impacto do bug 1 (`github_latest_tag` faz `return 0` na falha) e pede `GITHUB_TOKEN` ou redirects `releases/latest` no CI e nos instaladores.

## Key Findings

### Recommended Stack

Detalhes em `STACK.md`. Versões conferidas em 2026-12-10.

**Core technologies:**
- Caddy `2.11.9-alpine`: bordas pública e da tailnet — o Caddy busca certificados `.ts.net` no Tailscale local (doc oficial), basta montar o socket do tailscaled (D-05)
- Tailscale v1.106.4: tailnet e certificados — já instalado; exige MagicDNS + HTTPS ligados no admin
- `linuxserver/socket-proxy` `3.4.9-r0-ls109`: Docker somente leitura para o Uptime Kuma
- chezmoi v2.75.0 com `gpg.recipients`: cada arquivo cifrado para {mestra offline + zona}
- git-filter-repo v2.47.0 (`--sensitive-data-removal`, `--replace-text`) e gitleaks v8.30.1
- restic v0.20.0 com B2 pela API S3 (recomendação da doc do restic) + lifecycle "Keep only the last version"
- Forgejo Actions no Codeberg (hospedado limitado, desligado por padrão) com plano B no GitHub Actions do mirror; shellcheck v0.12.0, docker compose v5.8.1, Uptime Kuma 2.5.13

### Expected Features

Detalhes em `FEATURES.md`.

**Must have (table stakes):**
- Nenhum segredo em claro + gitleaks antes do push + revogação antes da reescrita
- Só 80/443 públicos; painéis e `docker.sock` fora da internet; clientes por HTTPS
- Caminho de volta documentado (inclui o console da Oracle como acesso de emergência)
- CI por perfil restaurado; backup fora da Oracle com restore testado; recuperação das chaves
- Allow-list por perfil, `private_` nos decifrados, docs em dia

**Should have (competitive):**
- Uma chave por zona e chaves de API do Itaú revogáveis
- Guarda no CI contra remoção silenciosa de `ci/`, `.forgejo/`, `AGENTS.md`, `.planning/`
- Checagem dos recipients de cada `.asc` no CI; autoteste por mutação; alertas de disco/memória/backup

**Defer (v2+):**
- Teste de bootstrap em container limpo; supply chain ampla

**Sugestões que faltam no PROJECT.md:** runbook de rotação de segredos, restore periódico, destino dos alertas, proteção da `main` contra force-push fora da janela da reescrita. Itens sem decisão: blocklist do Synapse (incluir, barato), Redis com `requirepass` ou fronteira documentada (incluir), religar confirmações de agentes no perfil Itaú (incluir junto de segredos), performance/escala (fora).

### Architecture Approach

Detalhes em `ARCHITECTURE.md`. Um Caddy, duas bordas separadas por bind; dados da VPS numa fonte única em `home/.chezmoidata/vps/`; um mapa caminho→zona que alimenta allow-list, recipients e CI; backup por systemd timer no host reportando ao Uptime Kuma.

**Major components:**
1. Borda pública e borda da tailnet (Caddy + tailscaled) — o que fica exposto e a quem
2. Zonas de confiança (classificador + allow-list + mapa + chaves) — quem decifra o quê
3. CI — render por perfil, lint, compose, `caddy validate`, gitleaks, recipients, guarda contra remoção
4. Backup — dumps → restic → B2 → retenção → alerta; restore testado
5. Bootstrap — Ubuntu limpo até as stacks no ar, com checklist manual

### Critical Pitfalls

Detalhes em `PITFALLS.md`.

1. **Lockout da VPS** — registrar regras e caminho de volta antes; uma camada por vez; security list por último
2. **Reescrita não desfaz vazamento** — revogar antes; re-clonar em todas as máquinas; conferir o mirror; a reescrita também invalida SHAs citados em `.planning/` e `docs/`
3. **Apply quebrado numa zona** — allow-list e recipients derivados do mesmo mapa, checados no CI por perfil; cuidado com `add --encrypt`/`re-add`/`edit` usando recipients locais
4. **Bind no IP do Tailscale no boot** — decidir entre `ip_nonlocal_bind`, ordem de units ou bind no Caddy; testar com reboot
5. **Restore nunca testado / senha perdida** — restore drill; senha do restic offline junto da chave mestra

## Implications for Roadmap

Based on research, suggested phase structure (granularidade fina: dividir onde fizer sentido):

### Phase 1: Contenção de segredos no código
**Rationale:** risco ativo (cookie válido) e barato; prepara a reescrita.
**Delivers:** cookie e token fora do código, gitleaks (pre-commit + config), `.gitignore` com padrões de segredo; revogação feita pelo usuário.
**Addresses:** table stakes de segredos. **Avoids:** reintroduzir segredo depois da limpeza.

### Phase 2: Reescrita do histórico
**Rationale:** depois da revogação e da limpeza, e cedo, para menos SHAs órfãos no planejamento.
**Delivers:** histórico sem os segredos, force-push confirmado, mirror conferido, re-clone nas máquinas, referências atualizadas.
**Uses:** git-filter-repo, gitleaks (`gitleaks git`).

### Phase 3: CI de volta com guarda contra remoção
**Rationale:** rede de segurança para os refactors de rede e de segredos.
**Delivers:** CI restaurado e verde, guarda de arquivos críticos, bug 1 corrigido (`return 1`), plano B documentado.

### Phase 4+: Rede da VPS (core value), possivelmente em 2-3 fases
**Rationale:** prioridade do ciclo; ordem interna travada pela segurança do acesso.
**Delivers:** registro da security list e caminho de volta → variáveis de domínio/IP → clientes e Hindsight por HTTPS → socket proxy e painéis na tailnet → fim dos listeners `http://:<porta>` → security list reduzida (manual). Inclui blocklist do Synapse.
**Implements:** duas bordas no Caddy, fonte única de dados da VPS.

### Phases seguintes
- **Allow-list por perfil + `private_`** (sem trocar chaves) → **Chaves por zona + chaves do Itaú + recuperação das chaves** (inclui religar confirmações de agentes no perfil Itaú)
- **Backup + restore + alertas** (depende das chaves da zona VPS e do socket proxy)
- **Bootstrap reproduzível** (consolida rede e backup)
- **Bugs restantes, versões fixas e higiene** (paralelizável; inclui Redis)
- **Docs em dia** (regra contínua + fechamento que substitui `docs/pontos-de-atencao.md`)

### Phase Ordering Rationale

- Segredos em claro primeiro porque o risco está ativo e a correção é pequena; a reescrita logo depois para invalidar menos referências.
- CI antes da rede e das chaves porque ambos mexem em templates usados por todos os perfis.
- Na rede, a ordem do ciclo 1 continua válida: registrar → variáveis → clientes → painéis → fechar portas → security list.
- Allow-list antes das chaves por zona; chaves antes do backup (credenciais da zona VPS).
- Bootstrap e docs fecham o ciclo consolidando o que as fases anteriores decidiram.

### Research Flags

Phases likely needing deeper research during planning:
- **Rede (painéis na tailnet):** socket do tailscaled no container, bind no IP do Tailscale no boot, portas e WebSocket do OmniRoute.
- **Chaves por zona:** desenho do mapa caminho→zona, helper de recriptografia, checagem de recipients no CI, fluxo no Windows/Itaú.
- **Reescrita do histórico:** procedimento com mirror, caches do GitHub e re-clone em cada máquina.
- **Backup:** consistência dos volumes SQLite, cotas do B2, restore drill.

Phases with standard patterns (skip research-phase):
- **CI:** restauração do que já funcionou no ciclo 1.
- **Contenção de segredos no código e higiene:** mudanças pontuais conhecidas.

## Confidence Assessment

| Area | Confidence | Notes |
|------|------------|-------|
| Stack | HIGH | Versões e comportamentos-chave conferidos em fontes oficiais em 2026-12-10 |
| Features | MEDIUM | Derivado do mapa local e de prática de domínio |
| Architecture | MEDIUM | Padrões consistentes com o código atual; detalhes de bind/boot a validar |
| Pitfalls | MEDIUM | Parte observada nesta sessão (HIGH), parte prática de domínio |

**Overall confidence:** MEDIUM

### Gaps to Address

- Bind no IP do Tailscale e socket do tailscaled no container: validar na pesquisa da fase de rede, com reboot real.
- Sintaxe da allowlist do gitleaks v8.30: conferir na fase de contenção.
- Cotas de transação do B2 com a frequência de `restic check`: medir na fase de backup.
- Runners do Codeberg: confirmar se as Actions hospedadas ainda atendem o repo ao reativar.
- Pesquisa feita inline pelo orquestrador (subagentes não concluíram neste ambiente): as fases com research flag devem rodar a pesquisa por fase (já ligada no config).

## Sources

### Primary (HIGH confidence)
- Caddy docs, Automatic HTTPS — domínios `.ts.net` via Tailscale local
- chezmoi docs — `gpg.recipients`, age com várias identidades/recipients
- restic docs — B2 pela API S3; lifecycle "Keep only the last version"
- git-filter-repo docs — `--replace-text`, `--sensitive-data-removal`
- Codeberg docs — Actions hospedadas limitadas e desligadas por padrão; Woodpecker com onboarding manual
- Redirects `github.com/<repo>/releases/latest` — versões em 2026-12-10

### Secondary (MEDIUM confidence)
- Prática de domínio: ufw × Docker, bind no IP do Tailscale no boot, caches após reescrita, push monitors do Uptime Kuma

### Tertiary (LOW confidence)
- Nenhuma afirmação usada como decisiva sem verificação

---
*Research completed: 2026-12-10*
*Ready for roadmap: yes*
