# Dotfiles Hardening, ciclo 2 (fabiosouzadev/dotfiles)

## What This Is

Repositório chezmoi público (Codeberg, com mirror no GitHub) que descreve o ambiente completo do Fabio — shell, editores, CLIs, ferramentas de IA e segredos GPG — em Arch/Ubuntu/WSL, macOS, Termux, Windows (pessoal e a estação do Itaú) e numa VPS pessoal na Oracle Cloud com 13 stacks Docker Compose e o Dockge. Este segundo ciclo retoma o hardening do ciclo 1, cujo planejamento e CI foram apagados no commit `ab483ce`, e o amplia: fecha a VPS, devolve o CI e corrige os bugs do mapa de 2026-12-10, contém os segredos por perfil e por chave, cria backup com restore testado, torna o bootstrap da VPS reproduzível e põe a documentação em dia.

## Core Value

Da internet só se alcança o Caddy em 80/443 com HTTPS; os painéis administrativos e o `docker.sock` só ficam ao alcance da tailnet — sem perder o acesso SSH/Tailscale à VPS.

## Requirements

### Validated

<!-- Já existe e funciona no repositório (mapa de 2026-12-10) ou foi entregue no ciclo 1. -->

- ✓ Detecção de ambiente e perfis (`personal`, `work`, `vps`, mais `ephemeral`/`headless`/`interactive`) em `home/.chezmoi.yaml.tmpl`, com overrides `CHEZMOI_*` — existing
- ✓ Dados por plataforma e feature flags em `home/.chezmoidata/` — existing
- ✓ Bootstrap por plataforma em `home/.chezmoiscripts/{linux,unix,darwin,windows,termux,vps}/` (50 scripts) com guards reutilizáveis em `home/.chezmoitemplates/` — existing
- ✓ Zsh modular em `home/dot_zshrc.d/` (19 módulos + 4 criptografados) — existing
- ✓ Configs de apps em `home/private_dot_config/` e configs dos assistentes de IA apontando para o OmniRoute (gateway) e o Hindsight (memória) — existing
- ✓ Segredos versionados com GPG (44 `encrypted_*.asc`, um recipient) e decifrados no apply — existing
- ✓ 13 stacks Docker Compose da VPS em `home/dot_local/opt/stacks/` e o Dockge, atrás do Caddy com hostnames HTTPS — existing
- ✓ Sync reverso de estado do Hermes e do OmniRoute (`hermes-sync`, `omniroute-sync`) — existing (com bugs conhecidos, ver Active)
- ✓ Documentação técnica em pt-BR em `docs/` — existing (desatualizada, ver Active)
- ✓ Templates e instaladores corrigidos: Ollama em modo root (A4), `termux.zsh` (A5), Composio/`multiplexer` (M2), `~/.ollama/models` preservado (M4), versão fixa do Ollama no macOS (B7) — ciclo 1, Phase 1
- ✓ Guards `script_is_instivo` (legado, nunca passa) e `script_arch_based_only` (Arch puro sai de propósito) documentados no próprio arquivo — ciclo 1, Phase 1
- ✓ Descoberta de versão com jq e fallback de jq com SHA fixo em `script_release_helpers`; glab no macOS — ciclo 1, Phase 1 (regrediu em `github_latest_tag`, ver Active)
- ✓ Rotas `/v1/*` e `/mcp/*` do Hindsight vão para o dataplane `hindsight:8888` (D-09) — ciclo 1, Phase 2 (`12bdda1`)

### Active

<!-- Escopo do ciclo 2. Hipóteses até serem entregues. IDs antigos (A1, M3, B10...) entre parênteses. -->

**Rede da VPS (prioridade — Core Value)**
- [ ] Regras atuais da security list da Oracle levantadas e documentadas em `docs/`, com o caminho de volta, antes de qualquer mudança de rede (A1)
- [ ] Nenhum container publica porta em todas as interfaces além de 80/443 do Caddy; o resto escuta em `127.0.0.1`, no IP do Tailscale ou só na rede Docker; o Caddy não tem mais blocos `http://:<porta>` (A1)
- [ ] Só fica público na 443 o serviço que tem login ou token próprio; o que não tem (a conferir: OpenKnowledge, API do Hermes) vai para a tailnet (D-02)
- [ ] Painéis administrativos (Dockge, dashboards do Hermes, do Hindsight e do OmniRoute, Qdrant, Uptime Kuma, noVNC do Camofox) só pela tailnet, com HTTPS servido pelo Caddy; VNC bruto e a API do Camofox sem porta no host (A1, A3)
- [ ] Uptime Kuma sem `docker.sock` com escrita (proxy somente leitura); Dockge com socket só pela tailnet (A3)
- [ ] OmniRoute com `ALLOW_API_KEY_REVEAL=false` (M1)
- [ ] Claude Code, Codex, opencode, openclaude e o cliente do Hindsight falam com a VPS por HTTPS ou Tailscale, a partir de variáveis de dados, nunca por `http://` no IP público (A2, M9)
- [ ] Domínio e IP da VPS vêm de variáveis em `home/.chezmoidata/vps/`, sem hardcode nos templates (inclusive `termux/data.yaml` e `known_hosts`) (B1)
- [ ] Caddy e Uptime Kuma sobem juntos sem conflito na 3001; volume do Uptime Kuma sem caminho fixo `/home/ubuntu` (M3)
- [ ] Synapse com a blocklist de preview de URL recomendada (`169.254.0.0/16`, `100.64.0.0/10`, faixas IPv6 privadas)
- [ ] Security list da Oracle reduzida a 80/443 mais o necessário para SSH/Tailscale, sem perder o acesso à VPS — passo manual do usuário (A1)

**Apply confiável: CI e bugs**
- [ ] CI de volta (render por perfil com dados simulados, `shellcheck`, `docker compose config`, regressões nomeadas e autoteste), verde a cada push no Codeberg (M8)
- [ ] `github_latest_tag` falha (`return 1`) quando a consulta ao GitHub falha (bug 1, regressão do M7)
- [ ] `hermes-sync` grava o manifest de skills completo e o `push` leva tudo o que o cabeçalho promete, inclusive o SQL do kanban (bugs 2, 3)
- [ ] `doctor` do `hermes-sync` e do `omniroute-sync` checa os caminhos reais do source e falha com blobs proibidos (bug 4)
- [ ] Setup SSH do Termux encontra a chave pelo nome de destino e usa o domínio atual (bug 5)
- [ ] `~/.ssh/config` gerenciado, com `Host vps`, para os aliases `vps-*` e `termux-*` (bug 6)
- [ ] `clone_or_update` atualiza os repositórios existentes (`pull --ff-only`) (bug 7)
- [ ] Entradas de `ai_tools.yaml` separam o pacote do comando pós-instalação (Hindsight coding agents, GSD) (bug 8)
- [ ] Instalações no host da VPS (Caddy do apt, camofox, units de usuário) não colidem com as stacks: um modo de deploy por serviço (bug 9)
- [ ] `chezmoi diff` funciona no Windows sem `delta` (pager calculado) (bug 10)
- [ ] Script de swap checa o filesystem e não recria um swapfile válido (bug 11)
- [ ] `DISPLAY`/`XAUTHORITY` só são exportados com GUI, sem quebrar a detecção de VPS (bug 12)
- [ ] Termux não carrega a stack zsh do desktop (zinit, starship, `compinit` repetidos) (bug 13)
- [ ] Loop de `.deb` do Ubuntu pula pacotes instalados e falha sem URL (bug 14)
- [ ] Bloco omarchy ignora `.config/dunst/**` (typo `dusnt`) (bug 15)

**Segredos contidos**
- [ ] Cookie `li_at` do LinkedIn e token do CodeArtifact fora do código (placeholder e `${env.CODEARTIFACT_AUTH_TOKEN}`); o usuário invalida a sessão do LinkedIn e confirma a revogação das 3 chaves antigas do histórico
- [ ] Histórico reescrito com `git filter-repo` sem os segredos em claro (cookie, token, chaves de `5e58d4a`, `b235eae`, `3df5df3`), com force-push no Codeberg e o mirror do GitHub atualizado
- [ ] Allow-list de segredos em todo perfil (`home/.chezmoiignore.tmpl`): stacks, Hermes e Camofox só na VPS; chaves de trabalho só no workplace certo; chaves SSH só onde são usadas; Itaú recebe só o que o Devin usa
- [ ] Uma chave de criptografia por zona de confiança (pessoal, VPS, Itaú): a chave presente na estação do Itaú não decifra o resto, e a chave de assinatura de commits do Itaú deixa de ser a chave mestra
- [ ] Chaves do OmniRoute e do Hindsight exclusivas do Itaú, revogáveis sozinhas (como já existe `omniroute-key-zup`)
- [ ] Arquivos decifrados e templates que usam `decrypt` com permissão restrita (`private_`; 0640 com o GID do container quando o container lê)
- [ ] gitleaks em pre-commit e no CI; `.gitignore` com padrões de segredo e estado (`.env`, `*.sqlite*`, `*.db`, `venv/`, `node_modules/`, `*.save`, `*.bak`)
- [ ] `hermes-sync`, `omniroute-sync` e o alias `hermes-sync-push` fazem `git add` só dos caminhos que mudaram, nunca `git add .`

**Backup e recuperação**
- [ ] Backup diário (systemd timer) de Postgres (`pg_dumpall`), Qdrant (snapshot) e volumes do Open WebUI, OpenKnowledge, Uptime Kuma e Dockge para o Backblaze B2 via restic, com retenção (`restic forget --prune`) e credenciais só como `encrypted_*.asc` (A6)
- [ ] Restore testado ao menos uma vez, fora dos dados de produção, com o procedimento documentado em `docs/` (A6)
- [ ] Procedimento documentado de backup offline e recuperação das chaves de criptografia (uma por zona), incluindo a importação antes do primeiro apply (M10)
- [ ] Uptime Kuma alerta disco e memória da VPS e falha do backup, por Matrix ou e-mail; healthcheck do Hindsight reativado (B10)

**Bootstrap da VPS reproduzível**
- [ ] `chezmoi init --apply` mais passos manuais documentados reconstroem a VPS do zero: Docker, `edge-network`, units `agentmemory.service` e `camofox.service` (versionadas ou removidas), regras da security list e registros DNS em `docs/`
- [ ] Monitores do Uptime Kuma e conexões do Open WebUI versionados ou documentados
- [ ] `chezmoi init --apply` testado num container limpo (Ubuntu) com chave de teste e segredos de fixture

**Reprodutibilidade e higiene**
- [ ] Versões fixas para `ollama/ollama`, Ollama nativo, `caddy`, ferramentas do mise e `@inkeep/open-knowledge` (M5)
- [ ] Uma única fonte de versão do OmniRoute lida pelo compose; Dockerfile órfão e referências antigas removidos (M6)
- [ ] OmniRoute com `APP_LOG_LEVEL=info`, heap e limite de memória dimensionados pelo uso medido com `docker stats` (B4, B5)
- [ ] ARENA_ELO_SYNC testado na versão atual; bloco `chatgpt-web-codex-browser` removido ou com motivo registrado (B2, B3)
- [ ] `HISTSIZE`/`SAVEHIST` finitos (B6); comentários de `hermes-sync` e `omniroute-sync` dizem GPG, não age (B8)
- [ ] Arquivos órfãos, legados e duplicados removidos: logs e chaves antigos do Synapse, `hyprland.conf.save`, Dockerfile e `omniroute.yaml` sem uso, `caddyfile_hermes`, sobras da Instivo, coderabbit, claude-code-router, externals vazios, aliases mortos (B9 e lista do mapa)
- [ ] Telemetria (métricas do Hermes, crash reports do Camofox, `autoUpdate` do Hindsight) só ligada por opção, por perfil

**Documentação em dia**
- [ ] `docs/` e `README.md` batem com os arquivos (versões, hostnames, contagens, CI, MCPs do Devin, rotas do Hindsight, redes do Hermes e do Open WebUI); o Quick Start aponta para o Codeberg ou explica o mirror e a importação da chave antes do `init --apply`
- [ ] Toda mudança de config atualiza a doc no mesmo commit, e uma única lista de pendências substitui o `docs/pontos-de-atencao.md` desatualizado
- [ ] README bilíngue (pt-BR e inglês) reescrito no fim do ciclo como porta de entrada didática para quem aprende chezmoi (conceitos com exemplos reais do repo), para quem quer montar a VPS (stack self-hosted no estado endurecido, sem detalhes sensíveis) e como referência do dono (máquina nova, operação, recuperação)

### Out of Scope

<!-- Fronteiras explícitas, com o motivo. -->

- Kubernetes, réplicas de Postgres, Redis Cluster, vários OmniRoute com balanceamento, Envoy, Prometheus — VPS pessoal de um nó; o ponto único de falha se resolve com backup e restore testado
- Trocar GPG por age como fim em si — o que resolve o risco é separar as chaves por zona; a ferramenta (GPG com recipients por arquivo, age ou gerenciador de senhas) sai da pesquisa
- Backup no Object Storage da Oracle — mesma conta da VPS; se a conta cair, perde os dois
- Gerenciar a security list da Oracle por código (Terraform/OCI CLI) — mudança rara e manual; documentar basta
- Novas ferramentas, stacks, plataformas ou automações — este ciclo endurece o que já existe
- Tirar do repo público os dados de trabalho (registry e gateway internos do Itaú, conta AWS e GitLab da Claro, hostnames corporativos, repositórios de trabalho em `repos.json`) — escolha do usuário: ficam como estão neste ciclo
- Supply chain ampla (checksums dos instaladores `curl | sh`, npm `@latest`/`@prerelease`, externals presos a SHA) — escolha do usuário; as versões fixas de M5 continuam no escopo
- Trocar os bypasses de TLS da estação do Itaú (`NODE_TLS_REJECT_UNAUTHORIZED=0`, `strict-ssl=false`, `http.sslVerify=false`) pela CA corporativa — escolha do usuário
- Aposentar a identidade age antiga e rotacionar segredos anteriores a `2941f72` — o usuário considera protegidas as 32 cópias `.age` do histórico
- Restaurar o `.planning/` do ciclo 1 — o ciclo 2 foi refeito semeado do anterior; o original segue em `ab483ce^`

## Context

- **Brownfield**: mapa em `.planning/codebase/` (2026-12-10, `876dbf5`). `CONCERNS.md` é a fonte dos itens deste ciclo e lista o estado de cada item antigo de `docs/pontos-de-atencao.md`.
- **Ciclo 1** ("Dotfiles Hardening", iniciado em 2026-11-24): Phase 1 completa (CI e correções de apply, 6/6 planos), Phase 2 com contexto reunido (D-01..D-10) e D-09 aplicado na VPS. O commit `ab483ce` (2026-12-09, "chore: add personal memories") apagou `.planning/`, `ci/`, `.forgejo/` e `AGENTS.md` sem mencionar isso na mensagem; tudo segue recuperável em `ab483ce^`. A causa não foi identificada — os helpers de sync e o alias `hermes-sync-push` fazem `git add` amplo no source dir, um caminho plausível.
- **Decisões de rede do ciclo 1** (D-01..D-10, em `git show ab483ce^:.planning/phases/02-rede-da-vps-com-caddy-e-tailscale/02-CONTEXT.md`): ponto de partida da fase de rede, reabertas na discussão da fase. Resumo: só fica público o que tem autenticação própria; painéis num nome `*.ts.net` com uma porta por painel e certificado do `tailscaled`; `docker-socket-proxy` para o Uptime Kuma; VNC bruto sai.
- **Repositórios públicos**: Codeberg (`origin`) e o mirror do GitHub, que sincroniza a cada push; 0 forks em 2026-12-10. Tudo o que é commitado fica público.
- **VPS**: Oracle Cloud (Always Free) com firewall do provedor (security list) não versionado; portas publicadas pelo Docker passam por fora do `ufw`, então a security list é a única barreira hoje. Tailscale habilitado (`home/.chezmoidata/vps/features.yaml`).
- **Estação do Itaú** (Windows, proxy corporativo com TLS interceptado): hoje recebe a chave GPG mestra (também a chave de assinatura de commits do Itaú) e quase todos os segredos, inclusive as chaves SSH privadas; o Devin roda aqui com MCPs pessoais (Hindsight, OmniRoute).
- **Limite técnico do chezmoi**: uma configuração de criptografia vale para todo o source state; separar chaves por zona exige pesquisa (recipients por arquivo, age, ou gerenciador de senhas via `rbw`, que já tem config em `home/private_dot_config/rbw/`), e a allow-list de cada perfil tem que ignorar tudo o que a chave dele não decifra, senão o apply falha.
- **Memória do projeto**: o usuário usa o Hindsight neste repositório (banco `coding-agent::chezmoi`).
- **Itens do mapa sem decisão** (Redis sem auth, confirmações de agentes desligadas e telemetria ligada, blocklist de preview do Synapse, gargalos de performance e limites de escala): avaliar na definição de requisitos.

## Constraints

- **Plataformas**: nenhuma mudança pode quebrar um perfil (Arch/Ubuntu pessoal, Zup/WSL, VPS, macOS, Termux, Windows pessoal, Itaú) — o repositório é o mesmo para todos
- **Acesso à VPS**: mudanças de rede e firewall não podem trancar o SSH/Tailscale; cada mudança precisa de caminho de volta documentado antes de ser aplicada
- **Segredos**: nenhum valor sensível em texto claro no repositório; o agente pode recriptografar com comandos que não exibem o conteúdo, com confirmação do usuário a cada vez, e nunca mostra valores de segredo
- **Reescrita de histórico**: o force-push no Codeberg só acontece com confirmação explícita do usuário na hora; clones existentes mantêm o histórico antigo, por isso a revogação vem antes
- **Custo**: soluções grátis ou dentro de cotas grátis (Oracle Always Free, Backblaze B2 10 GB)
- **Ação manual**: security list da Oracle, conta e bucket no B2, invalidar a sessão do LinkedIn, revogar e emitir chaves (OmniRoute, Hindsight) e gerar as chaves de criptografia novas são feitos pelo usuário, quando a fase correspondente chegar
- **Convenções**: documentação voltada ao usuário em pt-BR em `docs/`; Conventional Commits em inglês, direto em `main`; todo arquivo com fim de linha LF (`.gitattributes` `* text=auto eol=lf`; no Windows, `git ls-files --eol` deve mostrar `w/lf`)

## Key Decisions

<!-- Decisões que restringem o trabalho futuro. -->

| Decision | Rationale | Outcome |
|----------|-----------|---------|
| Prioridade do ciclo: VPS fechada (só Caddy 80/443 com HTTPS; painéis na tailnet) | Escolha do usuário entre as frentes | — Pending |
| Ciclo novo semeado do ciclo 1, sem restaurar o `.planning/` antigo | Escolha do usuário; o trabalho entregue na Phase 1 conta como Validated | — Pending |
| Segredos em texto claro: tirar do código, revogar e reescrever o histórico (filter-repo + force-push) | Repositórios públicos, 0 forks, cookie ainda válido até 2027-11-23 | — Pending |
| Allow-list de segredos em todo perfil e uma chave de criptografia por zona (pessoal, VPS, Itaú) | Hoje uma chave abre os 44 segredos e vive na estação corporativa | — Pending |
| Estação do Itaú recebe só o que o Devin usa, com chaves próprias revogáveis | Escolha do usuário; limita o estrago se o dispositivo for comprometido | — Pending |
| Agente pode recriptografar sem exibir conteúdo, com confirmação a cada vez | Viabiliza a troca de chaves; substitui a regra do ciclo 1 de não tocar em `encrypted_*.asc` | — Pending |
| D-01..D-10 do ciclo 1 como ponto de partida, reabertas na fase de rede | Escolha do usuário | — Pending |
| Backup no Backblaze B2 com restic | Fora da conta Oracle, 10 GB grátis, suporte nativo no restic (ciclo 1) | — Pending |
| Dados de trabalho no repo público, supply chain ampla e TLS do Itaú ficam fora do ciclo | Escolha do usuário | — Pending |
| README bilíngue e didático, reescrito numa fase no fim do ciclo | Pedido do usuário: o repo público deve ensinar quem chega; no fim, descreve o estado endurecido sem anunciar fraquezas abertas | — Pending |
| Documentação voltada ao usuário em pt-BR | Preferência do usuário (ciclo 1) | ✓ Good |

## Evolution

This document evolves at phase transitions and milestone boundaries.

**After each phase transition** (via `/gsd-transition`):
1. Requirements invalidated? → Move to Out of Scope with reason
2. Requirements validated? → Move to Validated with phase reference
3. New requirements emerged? → Add to Active
4. Decisions to log? → Add to Key Decisions
5. "What This Is" still accurate? → Update if drifted

**After each milestone** (via `/gsd:complete-milestone`):
1. Full review of all sections
2. Core Value check — still the right priority?
3. Audit Out of Scope — reasons still valid?
4. Update Context with current state

---
*Last updated: 2026-12-10 after initialization*
