# Requirements: Dotfiles Hardening, ciclo 2 (fabiosouzadev/dotfiles)

**Defined:** 2026-12-10
**Core Value:** Da internet só se alcança o Caddy em 80/443 com HTTPS; os painéis administrativos e o `docker.sock` só ficam ao alcance da tailnet — sem perder o acesso SSH/Tailscale à VPS.

Fontes: conversa de definição do ciclo, `.planning/codebase/CONCERNS.md` (bugs numerados e IDs antigos entre parênteses) e `.planning/research/`.

## v1 Requirements

### Histórico limpo (SEC)

- [ ] **SEC-03**: O histórico foi reescrito com `git filter-repo` sem os segredos em claro (cookie, token e chaves de `5e58d4a`, `b235eae`, `3df5df3`): force-push no Codeberg com confirmação explícita do usuário, mirror do GitHub conferido, source dirs das máquinas re-clonados, referências a commits em `.planning/` e `docs/` atualizadas e `gitleaks git` limpo

### Rede da VPS (NET)

- [ ] **NET-01**: As regras atuais da security list da Oracle e o caminho de volta estão documentados em `docs/` antes de qualquer mudança de rede (A1)
- [ ] **NET-02**: Nenhum container publica porta em todas as interfaces além de 80/443 do Caddy; o resto escuta em `127.0.0.1`, no IP do Tailscale ou só na rede Docker (A1)
- [ ] **NET-03**: O Caddy não tem listeners `http://:<porta>`; o que é público responde por hostname HTTPS na 443 (A1)
- [ ] **NET-04**: Só fica público na 443 o serviço com login ou token próprio; os que não têm (a conferir: OpenKnowledge, API do Hermes) vão para a tailnet (D-02)
- [ ] **NET-05**: O usuário acessa os painéis (Dockge, dashboards do Hermes, do Hindsight e do OmniRoute, Qdrant, Uptime Kuma, noVNC do Camofox) só pela tailnet, em HTTPS servido pelo Caddy com certificado `*.ts.net`; o VNC bruto e a API do Camofox não publicam porta no host (A1, A3)
- [ ] **NET-06**: O Uptime Kuma lê o Docker por um proxy somente leitura, sem montar `docker.sock`; o Dockge, que mantém o socket, só é alcançável pela tailnet (A3)
- [ ] **NET-07**: O OmniRoute roda com `ALLOW_API_KEY_REVEAL=false` (M1)
- [ ] **NET-08**: Domínio e host/IP da VPS vêm de variáveis em `home/.chezmoidata/vps/`, sem hardcode nos templates, inclusive `termux/data.yaml` e `known_hosts` (B1)
- [ ] **NET-09**: Claude Code, Codex, opencode, openclaude e o cliente do Hindsight falam com a VPS por HTTPS (ou Tailscale), com URLs renderizadas das variáveis, e nenhum template usa `http://` no IP público (A2, M9)
- [ ] **NET-10**: Caddy e Uptime Kuma sobem juntos sem conflito na 3001, e o volume do Uptime Kuma usa `{{ .chezmoi.homeDir }}` (M3)
- [ ] **NET-11**: O Synapse usa a blocklist de preview de URL recomendada, incluindo `169.254.0.0/16`, `100.64.0.0/10` e as faixas IPv6 privadas
- [ ] **NET-12**: A security list da Oracle está reduzida a 80/443 mais o necessário para SSH/Tailscale, sem perder o acesso à VPS — passo manual do usuário (A1)

### Bugs conhecidos (BUG)

- [ ] **BUG-02**: `hermes-sync` grava o manifest de skills completo, e o `push` leva tudo o que o cabeçalho promete, inclusive o SQL do kanban (bugs 2, 3)
- [ ] **BUG-03**: O `doctor` do `hermes-sync` e do `omniroute-sync` checa os caminhos reais do source e falha quando há blobs proibidos (bug 4)
- [ ] **BUG-04**: O setup SSH do Termux encontra a chave pelo nome de destino e usa o domínio atual (bug 5)
- [ ] **BUG-05**: `~/.ssh/config` é gerenciado, com `Host vps`, e os aliases `vps-*` e `termux-*` funcionam numa máquina nova (bug 6)
- [ ] **BUG-06**: `clone_or_update` atualiza os repositórios existentes com `pull --ff-only` (bug 7)
- [ ] **BUG-07**: As entradas de `ai_tools.yaml` separam o pacote do comando pós-instalação (Hindsight coding agents, GSD) (bug 8)
- [ ] **BUG-08**: Instalações no host da VPS (Caddy do apt, camofox, units de usuário) não colidem com as stacks: um modo de deploy por serviço (bug 9)
- [ ] **BUG-09**: `chezmoi diff` funciona no Windows sem `delta`, usando o pager calculado (bug 10)
- [ ] **BUG-10**: O script de swap checa o filesystem e não recria um swapfile válido (bug 11)
- [ ] **BUG-11**: `DISPLAY` e `XAUTHORITY` só são exportados com GUI, sem quebrar a detecção de VPS (bug 12)
- [ ] **BUG-12**: O Termux não carrega a stack zsh do desktop (zinit, starship e `compinit` repetidos) (bug 13)
- [ ] **BUG-13**: O loop de `.deb` do Ubuntu pula pacotes instalados e falha quando falta a URL (bug 14)
- [ ] **BUG-14**: O bloco omarchy ignora `.config/dunst/**` (corrige o typo `dusnt`) (bug 15)

### Backup e recuperação (BKP)

- [ ] **BKP-01**: Um systemd timer faz backup diário de Postgres (`pg_dumpall`), Qdrant (snapshot) e volumes do Open WebUI, OpenKnowledge, Uptime Kuma e Dockge para o Backblaze B2 via restic (API S3), com retenção (`restic forget --prune`) e credenciais só como `encrypted_*.asc` (A6)
- [ ] **BKP-02**: O restore foi testado ao menos uma vez, fora dos dados de produção, e o procedimento está em `docs/`: conta e bucket no B2, chave de acesso, segredos no chezmoi, agendamento e restore (A6)
- [ ] **BKP-04**: O Uptime Kuma alerta disco e memória da VPS e falha do backup, e o healthcheck do Hindsight está reativado (B10)
- [ ] **BKP-05**: Os alertas do Uptime Kuma chegam ao usuário por Matrix ou e-mail

### Bootstrap da VPS (BOOT)

- [ ] **BOOT-01**: `chezmoi init --apply` mais passos manuais documentados reconstroem a VPS do zero: Docker do repositório oficial, `edge-network`, units `agentmemory.service` e `camofox.service` (versionadas ou removidas), regras da security list e registros DNS em `docs/`
- [ ] **BOOT-02**: Os monitores do Uptime Kuma e as conexões do Open WebUI estão versionados ou documentados
- [ ] **BOOT-03**: `chezmoi init --apply` é testado num container limpo (Ubuntu) com chave de teste e segredos de fixture

### Reprodutibilidade (REL)

- [ ] **REL-01**: `ollama/ollama`, o Ollama nativo, `caddy`, as ferramentas do mise e o `@inkeep/open-knowledge` têm versão fixa (M5)
- [ ] **REL-02**: A versão do OmniRoute tem uma única fonte, lida pelo compose; o Dockerfile órfão e as referências antigas foram removidos (M6)
- [ ] **REL-03**: O OmniRoute roda com `APP_LOG_LEVEL=info`, com heap e limite de memória dimensionados pelo uso medido com `docker stats` (B4, B5)

### Higiene (HYG)

- [ ] **HYG-01**: ARENA_ELO_SYNC testado na versão atual, com o resultado no comentário, e o bloco `chatgpt-web-codex-browser` removido ou com o motivo registrado (B2, B3)
- [ ] **HYG-02**: `HISTSIZE` e `SAVEHIST` têm valor finito (B6)
- [ ] **HYG-03**: Os comentários de `hermes-sync` e `omniroute-sync` descrevem GPG, não age (B8)
- [ ] **HYG-04**: Arquivos órfãos, legados e duplicados foram removidos: logs e chaves antigos do Synapse, `hyprland.conf.save`, Dockerfile e `omniroute.yaml` sem uso, `caddyfile_hermes`, sobras da Instivo, coderabbit, claude-code-router, externals vazios e aliases mortos (B9)
- [ ] **HYG-05**: A telemetria (métricas do Hermes, crash reports do Camofox, `autoUpdate` do Hindsight) só fica ligada por opção, por perfil

### Documentação (DOC)

- [ ] **DOC-01**: `docs/` bate com os arquivos (versões, hostnames, contagens, CI, MCPs do Devin, rotas do Hindsight, redes do Hermes e do Open WebUI), e cada mudança de config atualiza a doc no mesmo commit
- [ ] **DOC-02**: Uma única lista de pendências substitui o `docs/pontos-de-atencao.md` desatualizado
- [ ] **DOC-03**: O README existe em duas versões, pt-BR e inglês, com o mesmo conteúdo e link de uma para a outra
- [ ] **DOC-04**: O README ensina chezmoi com exemplos reais do repositório: `.chezmoiroot`, templates e dados, detecção de perfis e feature flags, scripts `run_once`/`run_onchange` com guards, externals e criptografia
- [ ] **DOC-05**: O README explica a stack self-hosted da VPS (Caddy, Tailscale, Docker Compose, backup) no estado endurecido, sem expor detalhes sensíveis
- [ ] **DOC-06**: O README traz o guia de referência do dono: máquina nova (importar a chave antes do `init --apply`, Quick Start apontando para o Codeberg), operação do dia a dia e recuperação, com links para `docs/`

## v2 Requirements

Reconhecidos, mas fora do roadmap deste ciclo.

### Adiados na revisão do roadmap (fases "Rede de segurança" e "Segredos por zona" removidas pelo usuário)

- **CI-01**: O CI restaurado de `ab483ce^` (render por perfil com dados simulados, `shellcheck`, `docker compose config`, regressões nomeadas e autoteste) roda verde a cada push no Codeberg (M8)
- **CI-02**: O CI valida o Caddyfile renderizado com `caddy validate`
- **SEC-01**: O cookie `li_at` e o token do CodeArtifact saem do código (placeholder e `${env.CODEARTIFACT_AUTH_TOKEN}`), e o usuário invalidou a sessão do LinkedIn e confirmou a revogação das 3 chaves antigas do histórico
- **SEC-02**: gitleaks roda em pre-commit e no CI, com allowlist por caminho para `encrypted_*.asc` e `*.age`, e o `.gitignore` cobre `.env`, `*.sqlite*`, `*.db`, `venv/`, `node_modules/`, `*.save` e `*.bak`
- **SEC-04**: `hermes-sync`, `omniroute-sync` e o alias `hermes-sync-push` fazem `git add` só dos caminhos que mudaram, nunca `git add .`
- **BUG-01**: `github_latest_tag` faz `return 1` quando a consulta ao GitHub falha, e os instaladores abortam com mensagem clara (bug 1)
- **ZONE-01**: Um mapa caminho→zona versionado define a zona (pessoal, VPS, Itaú) de cada arquivo cifrado e de cada template que usa `decrypt`
- **ZONE-02**: Cada perfil recebe só o que usa, por allow-list em `home/.chezmoiignore.tmpl` derivada do mapa ou conferida contra ele: stacks, Hermes e Camofox só na VPS; chaves de trabalho só no workplace certo; chaves SSH só onde são usadas; a estação do Itaú só o que o Devin usa
- **ZONE-03**: Arquivos decifrados e templates que usam `decrypt` saem com permissão restrita (`private_`; 0640 com o GID do container quando um container lê)
- **ZONE-04**: Cada arquivo cifrado abre com a chave mestra offline e com a chave da sua zona; a chave presente na estação do Itaú não decifra os segredos das outras zonas; a recriptografia é feita por um helper que nunca exibe conteúdo, com confirmação do usuário a cada vez
- **ZONE-05**: A assinatura de commits na estação do Itaú usa uma chave que não é a chave mestra
- **ZONE-06**: A estação do Itaú usa chaves do OmniRoute e do Hindsight exclusivas, revogáveis sem afetar as outras máquinas
- **BKP-03**: O usuário tem procedimento documentado de backup offline e recuperação das chaves (mestra e de zona), incluindo a importação antes do primeiro apply (M10)

### Segurança

- **SECV2-01**: O CI falha se `ci/`, `.forgejo/`, `AGENTS.md` ou `.planning/` sumirem
- **SECV2-02**: Runbook de rotação de segredos em `docs/` (o que rotacionar, onde e em que ordem)
- **SECV2-03**: A `main` do Codeberg bloqueia force-push fora da janela da reescrita
- **SECV2-04**: O Redis exige senha (`requirepass` do `.env` cifrado) ou a fronteira de rede está documentada
- **SECV2-05**: As confirmações de ações destrutivas dos agentes estão religadas no perfil de trabalho (Itaú)

### Operação

- **OPSV2-01**: O acesso de emergência à VPS (console serial / Cloud Shell da Oracle) está documentado no caminho de volta
- **OPSV2-02**: O restore é repetido periodicamente (drill documentado)
- **OPSV2-03**: O CI tem plano B no GitHub Actions do mirror

## Out of Scope

| Feature | Reason |
|---------|--------|
| Kubernetes, réplicas de Postgres, Redis Cluster, vários OmniRoute, Envoy, Prometheus | VPS pessoal de um nó; o ponto único de falha se resolve com backup e restore testado |
| Trocar GPG por age como fim em si | O que resolve o risco é separar as chaves por zona |
| Backup no Object Storage da Oracle | Mesma conta da VPS; se a conta cair, perde os dois |
| Gerenciar a security list por código (Terraform/OCI CLI) | Mudança rara e manual; documentar basta |
| Novas ferramentas, stacks, plataformas ou automações | O ciclo endurece o que já existe |
| Tirar do repo público os dados de trabalho (Itaú, Claro, hostnames corporativos, `repos.json`) | Escolha do usuário neste ciclo |
| Supply chain ampla (checksums de `curl \| sh`, npm `@latest`, externals por SHA) | Escolha do usuário; as versões fixas de REL-01 continuam |
| Trocar os bypasses de TLS da estação do Itaú pela CA corporativa | Escolha do usuário |
| Aposentar a identidade age antiga e rotacionar segredos anteriores a `2941f72` | O usuário considera protegidas as cópias `.age` do histórico |
| Restaurar o `.planning/` do ciclo 1 | Ciclo refeito, semeado do anterior; o original segue em `ab483ce^` |
| Checagem de recipients de cada `.asc` no CI | Não incluída pelo usuário neste ciclo |
| Guia de fork no README | O usuário escolheu outros públicos para o README |

## Traceability

Which phases cover which requirements. Updated during roadmap creation.

| Requirement | Phase | Status |
|-------------|-------|--------|
| SEC-03 | Phase 1 | Pending |
| NET-01 | Phase 2 | Pending |
| NET-08 | Phase 2 | Pending |
| NET-09 | Phase 2 | Pending |
| NET-02 | Phase 3 | Pending |
| NET-03 | Phase 3 | Pending |
| NET-04 | Phase 3 | Pending |
| NET-05 | Phase 3 | Pending |
| NET-06 | Phase 3 | Pending |
| NET-07 | Phase 3 | Pending |
| NET-10 | Phase 3 | Pending |
| NET-11 | Phase 3 | Pending |
| NET-12 | Phase 3 | Pending |
| BKP-01 | Phase 4 | Pending |
| BKP-02 | Phase 4 | Pending |
| BKP-04 | Phase 4 | Pending |
| BKP-05 | Phase 4 | Pending |
| BUG-02 | Phase 4 | Pending |
| BUG-03 | Phase 4 | Pending |
| HYG-03 | Phase 4 | Pending |
| BUG-04 | Phase 5 | Pending |
| BUG-05 | Phase 5 | Pending |
| BUG-06 | Phase 5 | Pending |
| BUG-07 | Phase 5 | Pending |
| BUG-09 | Phase 5 | Pending |
| BUG-10 | Phase 5 | Pending |
| BUG-11 | Phase 5 | Pending |
| BUG-12 | Phase 5 | Pending |
| BUG-13 | Phase 5 | Pending |
| BUG-14 | Phase 5 | Pending |
| BOOT-01 | Phase 6 | Pending |
| BOOT-02 | Phase 6 | Pending |
| BOOT-03 | Phase 6 | Pending |
| BUG-08 | Phase 6 | Pending |
| REL-01 | Phase 7 | Pending |
| REL-02 | Phase 7 | Pending |
| REL-03 | Phase 7 | Pending |
| HYG-01 | Phase 7 | Pending |
| HYG-02 | Phase 7 | Pending |
| HYG-04 | Phase 7 | Pending |
| HYG-05 | Phase 7 | Pending |
| DOC-01 | Phase 8 | Pending |
| DOC-02 | Phase 8 | Pending |
| DOC-03 | Phase 8 | Pending |
| DOC-04 | Phase 8 | Pending |
| DOC-05 | Phase 8 | Pending |
| DOC-06 | Phase 8 | Pending |

**Coverage:**
- v1 requirements: 47 total
- Mapped to phases: 47
- Unmapped: 0 ✓

---
*Requirements defined: 2026-12-10*
*Last updated: 2026-12-10 after roadmap revision (fases 1 e 5 removidas)*
