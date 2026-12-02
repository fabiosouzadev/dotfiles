# Phase 2: Rede da VPS com Caddy e Tailscale - Context

**Gathered:** 2026-12-02
**Status:** Ready for planning

<domain>
## Phase Boundary

Da internet só se alcança o Caddy em 80/443 com HTTPS; os painéis administrativos e o `docker.sock` só ficam ao alcance da tailnet; todo cliente fala com a VPS por canal criptografado; e a security list da Oracle está documentada e reduzida sem perder o acesso SSH/Tailscale. Requisitos: NET-01..06, SEC-01, SEC-02, REL-01, HYG-01 (itens A1, A2, A3, M1, M3, M9 e B1 de `docs/pontos-de-atencao.md`).

Ordem interna (ROADMAP, travada): NET-01 (documentar a security list atual) antes de qualquer mudança de rede → HYG-01 → NET-05 e NET-06 → NET-04 por último. NET-04 é feita pelo usuário no console da Oracle, com uma sessão SSH aberta e o caminho de volta já documentado.

</domain>

<decisions>
## Implementation Decisions

### O que continua público (443 via Caddy, HTTPS)
- **D-01:** Continuam públicos, cada um por subdomínio HTTPS na 443 servido pelo Caddy: a API do OmniRoute, a API do Hindsight, a API do gateway do Hermes (8642), o Matrix/Synapse, o Open WebUI e o OpenKnowledge. Os listeners `http://:<porta>` do Caddy deixam de existir. As APIs do OmniRoute e do Hindsight ficam públicas porque os clientes também rodam em máquinas de trabalho (perfil Zup, com chave própria do OmniRoute) que podem não ter Tailscale.
- **D-02:** Regra para o que é público: só fica público o serviço que exige login ou token próprio. A pesquisa confere o OpenKnowledge e a API do Hermes (8642), que não mostram autenticação no compose. O que não tiver autenticação própria vai para a tailnet como os painéis. Não se põe basic auth no Caddy e não se aceita o risco.
- **D-03:** A API do Camofox (9377) fica só na rede Docker (`camofox-network`), sem porta no host. O Hermes já a usa em `http://camofox:9377`.
- **D-04:** Mapa resultante (D-01 a D-03 mais NET-03): só na tailnet ficam o Dockge, os dashboards do Hermes (9119), do Hindsight (9999) e do OmniRoute (20128), o Qdrant, o Uptime Kuma e o noVNC do Camofox. Nenhum serviço além do Caddy (80/443) publica porta em todas as interfaces.

### Painéis na tailnet
- **D-05:** Um único nome `*.ts.net` da VPS, com uma porta por painel (por exemplo `https://<vps>.<tailnet>.ts.net:5001` para o Dockge e `:3001` para o Uptime Kuma), mantendo os números de porta que o usuário já conhece sempre que não houver conflito. O Caddy obtém o certificado do `tailscaled`, e esses sites escutam só no IP do Tailscale. Sem build customizado do Caddy, sem plugin `caddy-tailscale`, sem DNS-01 e sem segredo novo.
- **D-06:** O Uptime Kuma deixa de montar `/var/run/docker.sock` e passa a falar com o Docker por um proxy de socket somente leitura (do tipo `docker-socket-proxy`), que libera só endpoints de leitura de containers, com imagem em versão fixa. Os monitores "Docker Container" continuam funcionando; a Phase 3 (REL-06) vai usá-los para acompanhar o healthcheck do Hindsight.
- **D-07:** O Dockge mantém `DOCKGE_ENABLE_CONSOLE=true` e o `docker.sock` (necessário para gerenciar as stacks). A proteção é ficar só na tailnet.
- **D-08:** No Camofox fica só o noVNC, servido pelo Caddy na tailnet em HTTPS. A porta de VNC bruto (`5901:5900`) sai e não é publicada em nenhuma interface.

### Hindsight: primeiro item do plano (NET-06)
- **D-09:** O primeiro item do plano corrige a rota da API do Hindsight no Caddy. Nos sites do Hindsight, `/v1/*` vai para `hindsight:8888`, e o resto continua em `hindsight:9999` até o dashboard ir para a tailnet (D-04, D-05). Esse é o padrão de ingress do próprio Hindsight, em que só `/v1` vai para a API. Motivo: o `apiUrl` dos clientes (`https://hindsight.fabiosouzadev.mywire.org`) cai no control plane, toda chamada `/v1/...` volta 404 em HTML, e o plugin coding-agents trata 404 como "vazio". Assim, nada do que ele grava chega ao servidor, em nenhum projeto ou máquina; em 2026-12-02 o banco `coding-agent::chezmoi` estava vazio. A mudança não mexe em portas nem na security list, então pode vir antes do NET-01 sem risco de perder acesso. O `apiUrl` dos clientes não muda nesta etapa; a troca para variáveis segue a ordem HYG-01 → NET-06.
- **D-10:** Validação do D-09, depois de aplicar na VPS: `/v1/default/banks/coding-agent%3A%3Achezmoi/documents?limit=1` responde JSON da API, não a página HTML 404 do control plane, e na sessão seguinte `hindsight_sync_status` mostra o seed do git (`gitlogPresent: true`). Depois disso, registrar no Hindsight as decisões das fases (`hindsight_ingest_document` com os CONTEXT.md), a pedido do usuário, que quer usar o Hindsight neste projeto.

### Herdado (travado em fases anteriores ou no PROJECT.md; não rediscutido)
- Público só pelo Caddy em 80/443; painéis administrativos só via Tailscale, também servidos pelo Caddy (PROJECT.md, Key Decisions).
- Segredos: a regra da Phase 1 (`01-CONTEXT.md`, D-09) vale aqui. Agentes não leem, não decifram, não editam, não recriam e não geram arquivos `encrypted_*.asc`. Se alguma mudança exigir segredo novo ou alteração dentro de um arquivo criptografado, ela vira passo manual do usuário descrito no plano. As decisões acima foram escolhidas para não precisar de segredo novo.
- SEC-02 e REL-01 não têm escolha: `ALLOW_API_KEY_REVEAL=false`; o Uptime Kuma perde o `ports` 3001 e o volume passa a usar `{{ .chezmoi.homeDir }}`.
- Documentação voltada ao usuário em pt-BR, em `docs/`. Commits em Conventional Commits em inglês, direto em `main`. O CI da Phase 1 roda a cada push e precisa continuar verde com as mudanças de compose, Caddyfile e dados.
- Gerenciar a security list por código (Terraform/OCI CLI) está fora do escopo; a mudança é manual no console (NET-04).

### Claude's Discretion
O usuário escolheu não discutir as áreas abaixo. A pesquisa propõe, respeitando as decisões acima.
- **Rotas dos clientes (NET-05, NET-06):** consequência de D-01. Claude Code, Codex, opencode, openclaude e o cliente do Hindsight usam as URLs HTTPS públicas, iguais para todos os perfis, renderizadas a partir de variáveis em `home/.chezmoidata/vps/`. A seleção da chave por `.settings.workplace "Zup"` continua como está. Rota da API do Hindsight: confirmado em 2026-12-02 que `hindsight.fabiosouzadev.mywire.org` vai para o control plane (9999), não para a API (8888); o D-09 corrige isso. A API fica pública e o dashboard vai para a tailnet.
- **Domínio canônico (HYG-01):** a pesquisa propõe as variáveis (algo como `vps.domain` e `vps.host`, e aliases se forem mantidos) em `home/.chezmoidata/vps/`. Restrição: `fabiosouzadev.mywire.org` fica, porque é o `server_name` do Matrix (`matrix.fabiosouzadev.mywire.org`); trocá-lo quebra a identidade dos usuários Matrix. Os outros domínios DDNS em uso (`ooguy.com`, `duckdns.org`, `publicvm.com`, `remotewire.net`) podem virar aliases em variável ou sair; se algum sair, registrar no doc. Ao final, nenhum template tem o IP ou `duckdns.org` fora dessas variáveis (critério 4), incluindo `home/.chezmoidata/termux/data.yaml` (`vps_host`) e `home/private_dot_ssh/private_known_hosts.tmpl`.
- **OmniRoute Live WS (20132):** segue quem a usa. Se só o dashboard usa, vai para a tailnet junto com ele; se clientes da API usam, fica pública na 443 junto com a API. Ajustar `LIVE_WS_ALLOWED_HOSTS`, `OMNIROUTE_PUBLIC_BASE_URL`, `NEXT_PUBLIC_BASE_URL` e `CORS_ORIGIN` às URLs novas, já que o dashboard passa a ser a URL ts.net.
- **Federação do Matrix:** continua funcionando pela 443 depois que a 8008 sai (delegação `.well-known/matrix/server`, se necessário). A pesquisa confere como a federação funciona hoje.
- **Caddy ↔ tailscaled:** como o container do Caddy obtém o certificado `*.ts.net` e escuta só no IP do Tailscale (socket do `tailscaled` montado, `network_mode`, `bind`), e se é preciso ligar MagicDNS e HTTPS no painel da tailnet (passo manual do usuário). Preocupação já registrada em STATE.md.
- **SSH e security list (NET-01, NET-04):** a pesquisa propõe as regras finais (SSH 22 público só com chave ou SSH só pela tailnet; UDP 41641 para conexão direta do Tailscale) e como levantar as regras atuais (cópia do console ou exportação somente leitura pelo OCI CLI no Cloud Shell). Sempre com caminho de volta documentado: o console da Oracle reabre regras sem depender de SSH, e o console serial dá acesso ao host. Nenhuma mudança pode trancar o SSH ou o Tailscale. O usuário decide as regras finais no momento de aplicar NET-04.
- **Firewall do host:** como garantir que nada além de 80/443 escute em todas as interfaces (`127.0.0.1`, IP do Tailscale ou só `expose`), considerando que o Docker passa por fora do `ufw` e que as imagens da Oracle trazem regras de iptables próprias.
- **Redes Docker:** o Dockge (rede padrão) e o Camofox (`camofox-network`) não estão na `edge-network`. A pesquisa decide como o Caddy os alcança, preservando o isolamento do Camofox.
- **Documentação:** doc em `docs/` (pt-BR) com a security list antes e depois, o caminho de volta e o mapa de acesso (o que é público, o que é tailnet e as portas no nome ts.net). Nome e estrutura a critério do planejamento, no padrão dos docs existentes.

</decisions>

<canonical_refs>
## Canonical References

**Downstream agents MUST read these before planning or implementing.**

### Requisitos e problemas
- `docs/pontos-de-atencao.md` — fonte dos requisitos; seções A1, A2, A3, M1, M3, M9 e B1
- `.planning/REQUIREMENTS.md` — NET-01..06, SEC-01, SEC-02, REL-01, HYG-01
- `.planning/ROADMAP.md` — Phase 2: critérios de sucesso, ordem interna e ação manual
- `.planning/PROJECT.md` — Key Decisions (Caddy em 80/443 e painéis via Tailscale; security list documentada) e Constraints (acesso à VPS, ação manual, segredos, custo)
- `.planning/STATE.md` — Blockers/Concerns da Phase 2 (Caddy ↔ tailscaled para `*.ts.net`; NET-04 manual)

### Decisões anteriores
- `.planning/phases/01-apply-em-todo-perfil-e-ci/01-CONTEXT.md` — D-09 (segredos) e D-04 a D-08 (CI no Codeberg que renderiza templates e roda `docker compose config`)

### Arquitetura e convenções
- `docs/arquitetura.md` — arquitetura do repositório e guards
- `docs/stack-e-integracoes.md` — stacks da VPS e integrações
- `docs/convencoes-e-testes.md` — convenções de scripts e do CI
- `.planning/codebase/INTEGRATIONS.md`, `.planning/codebase/ARCHITECTURE.md` — mapas do código (têm erros conhecidos; confirmar no código)

</canonical_refs>

<code_context>
## Existing Code Insights

### Reusable Assets
- `home/.chezmoidata/vps/features.yaml`: `features.tailscale.enabled: true`. O Tailscale já é instalado no host por `home/.chezmoiscripts/unix/run_once_after_556-configure-tailscale.sh.tmpl` (o `tailscale up` é manual).
- Snippet `(common)` do `Caddyfile.tmpl` (encode, headers de segurança, log JSON), reaproveitável nos sites novos.
- `edge-network` (externa) já liga o Caddy a hermes, omniroute, hindsight, uptime-kuma, openwebui, openknowledge, synapse e qdrant; esses serviços já usam `expose` em vez de `ports`.
- CI da Phase 1: `.forgejo/workflows/validate.yml`, `ci/render.sh`, `ci/compose-config.sh`, `ci/check-regressions.sh` e dados simulados em `ci/profiles/`. Valida as mudanças desta fase; ajustar `ci/profiles/` se surgirem variáveis novas em `home/.chezmoidata/vps/`.

### Established Patterns
- O Caddy publica 80, 443, 443/udp e mais 11 portas HTTP (3001, 6333, 8008, 8084, 8085, 8642, 9119, 9999, 20128, 20129, 20132), cada uma num bloco `http://:<porta>` ao lado dos nomes de domínio.
- O Camofox publica 9377, 6080 e 5901 direto, com `VNC_BIND=0.0.0.0`. O Dockge publica 5001 direto e monta `docker.sock`. O Uptime Kuma publica 3001 (conflito com o Caddy), monta `docker.sock` com escrita e usa o volume `/home/ubuntu/...`.
- Domínios: `*.fabiosouzadev.mywire.org` é o principal e o `server_name` do Matrix; há aliases em `*.fabiosouzadev.ooguy.com`, `*-fabiosouzadev.duckdns.org`, `hindsight-fabiosouzadev.publicvm.com` e `hindsight.fabiosouzadev.remotewire.net`. O IP `193.123.97.209` está hardcoded nos quatro clientes do OmniRoute e em `LIVE_WS_ALLOWED_HOSTS`.
- Os clientes escolhem a chave do OmniRoute por `.settings.workplace "Zup"` (`encrypted_omniroute-key-zup.txt.asc`).
- Hindsight: todos os nomes `hindsight.*` do Caddyfile vão para `hindsight:9999`, o control plane em Next.js. `GET /api/health` responde `{"status":"ok","service":"hindsight-control-plane","dataplane":{"status":"connected","url":"http://localhost:8888"}}`: a API está saudável no mesmo container, só falta a rota `/v1/*` no Caddy. O plugin coding-agents usa `/v1/default/banks/...` e `/v1/version`.
- O `ufw` libera só 80/443 (`home/.chezmoiscripts/vps/run_once_after_530-install-caddy.sh.tmpl`), mas as portas publicadas pelo Docker passam por fora dele; hoje a security list da Oracle é a única barreira.

### Integration Points
- Caddy: `home/dot_local/opt/stacks/caddy/compose.yaml.tmpl`, `home/dot_local/opt/stacks/caddy/Caddyfile.tmpl`
- Stacks: `home/dot_local/opt/stacks/camofox/compose.yaml.tmpl`, `home/dot_local/opt/dockge/compose.yaml.tmpl`, `home/dot_local/opt/stacks/uptime-kuma/compose.yaml.tmpl`, `home/dot_local/opt/stacks/omniroute/compose.yaml.tmpl`, `home/dot_local/opt/stacks/hindsight/compose.yaml.tmpl`, `home/dot_local/opt/stacks/synapse/` (federação)
- Clientes: `home/dot_claude/settings.json.tmpl`, `home/dot_codex/private_config.toml.tmpl`, `home/private_dot_config/opencode/opencode.json.tmpl`, `home/dot_zshrc.d/604-openclaude.zsh.tmpl`, `home/dot_hindsight/coding-agent.json.tmpl`
- Dados: `home/.chezmoidata/vps/` (variáveis novas de domínio e host), `home/.chezmoidata/termux/data.yaml`, `home/private_dot_ssh/private_known_hosts.tmpl`
- Docs: novo documento em `docs/` (pt-BR)

</code_context>

<specifics>
## Specific Ideas

- Os painéis mantêm, no nome ts.net da VPS, os números de porta que o usuário já conhece.
- As máquinas de trabalho (perfil Zup) podem não ter Tailscale; por isso as APIs que os clientes usam ficam públicas em HTTPS, protegidas pelo token de cada serviço.
- A Phase 3 (REL-06) vai usar os monitores Docker do Uptime Kuma, via proxy somente leitura, para acompanhar o healthcheck do Hindsight.

</specifics>

<deferred>
## Deferred Ideas

None — discussion stayed within phase scope.

</deferred>

---

*Phase: 02-rede-da-vps-com-caddy-e-tailscale*
*Context gathered: 2026-12-02*
