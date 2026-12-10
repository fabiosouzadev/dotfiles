# Roadmap: Dotfiles Hardening, ciclo 2 (fabiosouzadev/dotfiles)

## Overview

O ciclo começa limpando os segredos em texto claro do histórico público. Em seguida, a VPS é fechada em duas fases: primeiro os clientes migram para HTTPS a partir de variáveis e o caminho de volta fica documentado; depois os painéis vão para a tailnet e só o Caddy em 80/443 fica público. Na sequência, os dados da VPS ganham backup diário com restore testado e alertas, os bugs de apply das estações são corrigidos, a VPS fica reconstruível a partir do repositório e versões e sobras são acertadas. O ciclo fecha com a documentação em dia e um README bilíngue que ensina quem chega ao repositório. CI, varredura de segredos e segredos por zona ficaram para a v2.

## Phases

**Phase Numbering:**
- Integer phases (1, 2, 3): Planned milestone work
- Decimal phases (2.1, 2.2): Urgent insertions (marked with INSERTED)

Decimal phases appear between their surrounding integers in numeric order.

- [ ] **Phase 1: Histórico limpo** - Reescrita do histórico sem os segredos em claro, com force-push confirmado e todas as máquinas no histórico novo
- [ ] **Phase 2: Clientes por HTTPS e caminho de volta** - Domínio e IP em variáveis, clientes por HTTPS e security list documentada com o caminho de volta
- [ ] **Phase 3: VPS fechada** - Painéis e docker.sock só na tailnet, só 80/443 públicos pelo Caddy e security list reduzida
- [ ] **Phase 4: Backup, restore e alertas** - Backup diário para o B2 com restore testado, alertas por Matrix ou e-mail e syncs completos
- [ ] **Phase 5: Apply confiável nas estações** - Bugs de apply e provisionamento em Linux, Windows, Termux e omarchy corrigidos
- [ ] **Phase 6: Bootstrap reproduzível da VPS** - VPS reconstruível do zero com o repositório e um checklist, testada em container limpo
- [ ] **Phase 7: Versões fixas e higiene** - Versões explícitas, OmniRoute medido, sobras removidas e telemetria opt-in
- [ ] **Phase 8: Documentação e README** - docs/ em dia e README bilíngue e didático para quem chega ao repositório

## Phase Details

### Phase 1: Histórico limpo
**Goal**: O histórico público no Codeberg e no mirror do GitHub não contém mais os segredos em claro, e todas as máquinas seguem o histórico novo.
**Depends on**: Nothing (first phase)
**Requirements**: SEC-03
**Success Criteria** (what must be TRUE):
  1. `gitleaks git` no histórico novo não encontra o cookie, o token nem as chaves de `5e58d4a`, `b235eae` e `3df5df3`.
  2. O force-push no Codeberg só aconteceu depois da confirmação explícita do usuário, e o mirror do GitHub mostra o mesmo histórico.
  3. Os source dirs do chezmoi nas máquinas em uso (Linux pessoal, VPS, estação do Itaú) seguem o histórico novo, e `chezmoi update` funciona em cada uma.
  4. As referências a commits em `.planning/` e `docs/` apontam para commits que existem no histórico novo.
**Plans**: TBD
**Notas**: fase de um requisito só, isolada de propósito: a operação é destrutiva e envolve todas as máquinas. Roda primeiro para que poucos SHAs citados fiquem órfãos. `git filter-repo` num clone novo (`--sensitive-data-removal`, `--replace-text`). Reescrever não desfaz o vazamento: as credenciais precisam ser invalidadas/revogadas pelo usuário antes do force-push (o requisito que cobria isso foi para a v2).

### Phase 2: Clientes por HTTPS e caminho de volta
**Goal**: Todos os clientes falam com a VPS por HTTPS a partir de variáveis de dados, e o estado atual da rede e o caminho de volta estão documentados antes de qualquer porta fechar.
**Depends on**: Nothing (independente da Phase 1)
**Requirements**: NET-01, NET-08, NET-09
**Success Criteria** (what must be TRUE):
  1. Existe em `docs/` (pt-BR) o registro das regras atuais da security list da Oracle e o caminho de volta para o caso de o SSH ou o Tailscale pararem de responder.
  2. Claude Code, Codex, opencode, openclaude e o cliente do Hindsight funcionam com URLs HTTPS renderizadas de variáveis em `home/.chezmoidata/vps/`, inclusive numa máquina de trabalho sem Tailscale.
  3. Uma busca pelo IP público e pelos domínios DDNS nos templates não encontra nada fora dessas variáveis, inclusive em `termux/data.yaml` e `known_hosts`.
**Plans**: TBD
**Notas**: ponto de partida nas decisões D-01..D-10 do ciclo 1 (`ab483ce^:.planning/phases/02-rede-da-vps-com-caddy-e-tailscale/02-CONTEXT.md`), reabertas na discussão da fase. `fabiosouzadev.mywire.org` fica: é o `server_name` do Matrix. Sem CI neste ciclo: validar o render dos perfis afetados (`chezmoi execute-template`, `chezmoi apply --dry-run`) a cada mudança.

### Phase 3: VPS fechada
**Goal**: Da internet só se alcança o Caddy em 80/443 com HTTPS; os painéis administrativos e o `docker.sock` só ficam ao alcance da tailnet, sem perder o acesso SSH/Tailscale.
**Depends on**: Phase 2
**Requirements**: NET-02, NET-03, NET-04, NET-05, NET-06, NET-07, NET-10, NET-11, NET-12
**Success Criteria** (what must be TRUE):
  1. De um dispositivo na tailnet, o usuário abre por HTTPS (`*.ts.net`) o Dockge, os painéis do Hermes, do Hindsight e do OmniRoute, o Qdrant, o Uptime Kuma e o noVNC do Camofox; de fora da tailnet nenhum deles responde.
  2. Na VPS, `ss -tlnp` e `docker ps` mostram só 80/443 publicados em todas as interfaces, o Caddy não tem listeners `http://:<porta>`, e só os serviços com login ou token próprio respondem na 443.
  3. O Uptime Kuma monitora containers por um proxy somente leitura, sem `docker.sock`; Caddy e Uptime Kuma sobem juntos sem conflito na 3001; o OmniRoute não revela chaves de API; e o Synapse não gera preview de URLs em faixas privadas e de metadata.
  4. Depois de o usuário reduzir a security list a 80/443 (mais o necessário para SSH/Tailscale), o SSH e o Tailscale continuam funcionando, os painéis voltam após um reboot da VPS, e um scan externo não encontra outra porta aberta.
**Plans**: TBD
**Ordem interna**: painéis na tailnet e proxy do socket → fim dos listeners HTTP e das portas extras → security list por último. Ação manual: ligar MagicDNS e HTTPS no admin da tailnet; reduzir a security list no console da Oracle com uma sessão SSH aberta e o caminho de volta da Phase 2 em mãos. Sem CI: validar `docker compose config` e o Caddyfile renderizado antes de aplicar na VPS.

### Phase 4: Backup, restore e alertas
**Goal**: Se o disco ou a instância da VPS se perderem, o usuário recupera os dados a partir de um backup diário fora da Oracle, e falhas de disco, memória ou backup viram alerta.
**Depends on**: Phase 3
**Requirements**: BKP-01, BKP-02, BKP-04, BKP-05, BUG-02, BUG-03, HYG-03
**Success Criteria** (what must be TRUE):
  1. Um systemd timer faz todo dia o backup de Postgres, Qdrant e dos volumes para o B2 via restic, e `restic snapshots` mostra um snapshot por dia com a retenção aplicada; as credenciais existem no repositório só cifradas.
  2. O usuário restaurou ao menos uma vez, fora da produção, o Postgres, o Qdrant e um volume, seguindo o documento em `docs/`.
  3. O usuário recebe por Matrix ou e-mail os alertas do Uptime Kuma quando disco ou memória passam do limite ou quando o backup falha, e o Hindsight aparece como `healthy`/`unhealthy` em `docker ps`.
  4. `hermes-sync push` leva tudo o que promete (manifest completo e SQL do kanban), o `doctor` dos dois syncs falha quando há blobs proibidos no source, e os comentários deles descrevem GPG.
**Plans**: TBD
**Notas**: restic pela API S3 do B2, com o lifecycle "Keep only the last version" (pesquisa). As credenciais do backup usam a chave GPG atual (segredos por zona foram para a v2). Depende da Phase 3 pelo proxy do socket e pelos monitores do Uptime Kuma. Ação manual: criar a conta e o bucket no Backblaze B2 e gerar a chave de acesso.

### Phase 5: Apply confiável nas estações
**Goal**: `chezmoi apply` numa estação (Linux, Windows, Termux, omarchy) faz o que promete, sem passos manuais escondidos.
**Depends on**: Phase 2
**Requirements**: BUG-04, BUG-05, BUG-06, BUG-07, BUG-09, BUG-10, BUG-11, BUG-12, BUG-13, BUG-14
**Success Criteria** (what must be TRUE):
  1. Numa máquina nova, `ssh vps` e os aliases `vps-*`/`termux-*` funcionam pelo `~/.ssh/config` gerenciado, e o setup SSH do Termux encontra a chave.
  2. Reaplicar o repositório atualiza os repositórios clonados, instala as ferramentas de IA sem pacotes npm espúrios, pula `.deb` já instalados e falha quando falta a URL.
  3. `chezmoi diff` funciona no Windows sem `delta`; o script de swap não quebra em ext4 nem recria um swapfile válido; `DISPLAY` só é exportado com GUI.
  4. Um shell novo no Termux abre sem carregar zinit, starship e `compinit` da stack do desktop, e o omarchy não recebe `.config/dunst/`.
**Plans**: TBD
**Notas**: depende da Phase 2 porque o `~/.ssh/config` e o Termux usam as variáveis de domínio.

### Phase 6: Bootstrap reproduzível da VPS
**Goal**: A VPS pode ser reconstruída do zero só com o repositório e um checklist documentado.
**Depends on**: Phase 3, Phase 4
**Requirements**: BOOT-01, BOOT-02, BOOT-03, BUG-08
**Success Criteria** (what must be TRUE):
  1. Seguindo `docs/`, uma instância Ubuntu limpa chega às stacks no ar com `chezmoi init --apply` e os passos manuais listados (Docker do repositório oficial, `edge-network`, Tailscale, security list, DNS).
  2. Nenhuma instalação no host colide com as stacks (um modo de deploy por serviço), e `agentmemory.service` e `camofox.service` estão versionadas ou removidas.
  3. Os monitores do Uptime Kuma e as conexões do Open WebUI estão versionados ou documentados o bastante para recriá-los.
  4. `chezmoi init --apply` roda num container limpo (Ubuntu) com chave de teste e segredos de fixture.
**Plans**: TBD

### Phase 7: Versões fixas e higiene
**Goal**: Reaplicar o repositório amanhã produz o mesmo ambiente de hoje, e o repositório não carrega sobras.
**Depends on**: Phase 3
**Requirements**: REL-01, REL-02, REL-03, HYG-01, HYG-02, HYG-04, HYG-05
**Success Criteria** (what must be TRUE):
  1. `ollama/ollama`, o Ollama nativo, `caddy`, as ferramentas do mise e o `@inkeep/open-knowledge` têm versão explícita, e todos os perfis continuam renderizando sem erro.
  2. A versão do OmniRoute vem de uma única fonte, e o OmniRoute roda com log `info`, heap e limite de memória medidos com `docker stats`, ARENA_ELO_SYNC testado e o bloco `chatgpt-web-codex-browser` resolvido.
  3. As sobras listadas (logs e chaves antigos do Synapse, `hyprland.conf.save`, Instivo, coderabbit, claude-code-router, externals vazios, aliases mortos) não existem mais, e um zsh novo abre com `HISTSIZE` e `SAVEHIST` finitos.
  4. A telemetria do Hermes, do Camofox e do Hindsight só liga quando o perfil opta por ela.
**Plans**: TBD
**Notas**: depois da Phase 3 porque mexe nos mesmos composes do OmniRoute e do Caddy.

### Phase 8: Documentação e README
**Goal**: Quem chega ao repositório aprende chezmoi e a stack da VPS com exemplos reais, e a documentação descreve o estado endurecido como ele é.
**Depends on**: Phase 1, Phase 2, Phase 3, Phase 4, Phase 5, Phase 6, Phase 7
**Requirements**: DOC-01, DOC-02, DOC-03, DOC-04, DOC-05, DOC-06
**Success Criteria** (what must be TRUE):
  1. O README existe em pt-BR e em inglês, com o mesmo conteúdo e link de uma versão para a outra.
  2. Um leitor que não conhece chezmoi entende, pelo README e com exemplos do próprio repositório, como funcionam `.chezmoiroot`, templates e dados, perfis e feature flags, scripts com guards, externals e criptografia.
  3. O README explica a stack da VPS (Caddy, Tailscale, Docker Compose, backup) no estado endurecido, sem hostnames de painéis, IPs ou detalhes que ajudem um ataque, e traz o guia do dono: máquina nova (importar a chave antes do `init --apply`), operação e recuperação, com links para `docs/`.
  4. `docs/` bate com os arquivos (versões, hostnames, contagens, MCPs, rotas, e o que diz sobre CI corresponde ao que existe), e uma única lista de pendências substitui `docs/pontos-de-atencao.md`.
**Plans**: TBD
**Notas**: a regra de atualizar a doc no mesmo commit da config vale desde a Phase 1; esta fase fecha a conferência e reescreve o README sobre o estado final.

## Progress

**Execution Order:**
Phases execute in numeric order: 1 → 2 → 3 → 4 → 5 → 6 → 7 → 8

| Phase | Plans Complete | Status | Completed |
|-------|----------------|--------|-----------|
| 1. Histórico limpo | 0/TBD | Not started | - |
| 2. Clientes por HTTPS e caminho de volta | 0/TBD | Not started | - |
| 3. VPS fechada | 0/TBD | Not started | - |
| 4. Backup, restore e alertas | 0/TBD | Not started | - |
| 5. Apply confiável nas estações | 0/TBD | Not started | - |
| 6. Bootstrap reproduzível da VPS | 0/TBD | Not started | - |
| 7. Versões fixas e higiene | 0/TBD | Not started | - |
| 8. Documentação e README | 0/TBD | Not started | - |
