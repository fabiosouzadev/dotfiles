---
last_mapped_commit: 03c540a4562c5dfb137d0506d41f080e78b910d4
last_mapped_at: 2026-12-04
---
# External Integrations

**Analysis Date:** 2026-12-04

Scope: the services this repo configures or talks to — the self-hosted VPS stacks under `home/dot_local/opt/stacks/`, the Caddy front door, the AI clients and their MCP servers, LLM providers, source hosts, DNS and Tailscale. Hostnames below come from tracked files; IP addresses and secret values are deliberately left out. The pt-BR counterpart is `docs/stack-e-integracoes.md` (partly stale: it still lists Hermes `v0.23.3`, Hermes MCP servers and platforms that the current config no longer declares, DuckDNS as the main domain, and "no CI").

## APIs & External Services

**LLM gateway — OmniRoute (self-hosted on the VPS):**
- One entry point for LLM traffic from the workstation AI clients and from the VPS agents (Hermes, Hindsight). Upstream providers, routes/combos and their keys live in OmniRoute's own state, not in plaintext templates: SQLite `storage.sqlite` under `~/.local/opt/stacks/omniroute/data` (exported by `omniroute-sync` to `home/dot_local/opt/stacks/omniroute/restore/encrypted_private_config.sql.asc`) and the stack `.env` (`home/dot_local/opt/stacks/omniroute/encrypted_dot_env.asc`).
  - Stack: `home/dot_local/opt/stacks/omniroute/compose.yaml.tmpl` — dashboard `20128`, OpenAI/Anthropic-compatible API `20129`, live WebSocket `20132` (`OMNIROUTE_ENABLE_LIVE_WS=true`). Inside Docker the API is `http://omniroute:20129/v1`.
  - Backing services: Redis (`REDIS_URL=redis://redis:6379/0`, `QUOTA_STORE_DRIVER=redis`) and Qdrant memory (`QDRANT_ENABLED`, `QDRANT_HOST=qdrant`, collection `omniroute-memory`, embedding model `mistral/mistral-embed`, vector size 1024, `QDRANT_API_KEY` from `.env`).
  - Outbound syncs: model pricing from LiteLLM (`PRICING_SYNC_SOURCES=litellm`, every 43200 s), models.dev metadata (`MODELS_DEV_SYNC_ENABLED`), context-window reconcile; arena ELO sync is off (`ARENA_ELO_SYNC_ENABLED=false`, commented as broken in this version).
  - URL settings: `OMNIROUTE_PUBLIC_BASE_URL`, `NEXT_PUBLIC_BASE_URL`, `CORS_ORIGIN` (all `https://omniroute.fabiosouzadev.mywire.org`), `LIVE_WS_ALLOWED_HOSTS` (container names, localhost, the VPS public IP and both dashboard URLs), `BASE_URL=http://127.0.0.1:20128`.
  - Other env names set in the compose file: `REQUIRE_API_KEY`, `ALLOW_API_KEY_REVEAL`, `ENABLE_TLS_FINGERPRINT`, `CLI_COMPAT_ALL`, `APP_LOG_LEVEL` (`debug`), `OMNIROUTE_MEMORY_MB` / `NODE_OPTIONS` (512 MB heap), `RATE_LIMIT_MAX_WAIT_MS`, `PROXY_HEALTH_INTERVAL_MS`, `OMNIROUTE_DISABLE_CREDENTIAL_HEALTH_CHECK`, `OMNIROUTE_DISABLE_TOKEN_HEALTHCHECK`.
  - A commented `chatgpt-web-codex-browser` sidecar (built from `github.com/diegosouzapw/OmniRoute.git#release/v3.8.51`, `CDP_PROXY_TOKEN`) is still in the file.

**AI clients routed through OmniRoute:**

| Client | Config | Endpoint setting | Credential | Model alias |
|--------|--------|------------------|------------|-------------|
| Claude Code | `home/dot_claude/settings.json.tmpl` | `env.ANTHROPIC_BASE_URL` = `http://<VPS public IP>:20129/v1` | `env.ANTHROPIC_AUTH_TOKEN` | `reasoning` for `ANTHROPIC_MODEL`, `ANTHROPIC_SMALL_FAST_MODEL` and the opus/sonnet/haiku defaults (top-level `model` is `opus[1m]`) |
| Codex CLI | `home/dot_codex/private_config.toml.tmpl`, `home/dot_codex/auth.json.tmpl`, `home/dot_codex/omniroute.config.toml.tmpl` | `[model_providers.omniroute] base_url` = same IP URL, `wire_api = "responses"`, `requires_openai_auth = false` | `env_key = "OMNIROUTE_API_KEY"`; `auth.json` `OPENAI_API_KEY` | `omniroute/coding` |
| OpenCode | `home/private_dot_config/opencode/opencode.json.tmpl` | provider `omniroute` via `@ai-sdk/openai-compatible`, `options.baseURL` = same IP URL | `options.apiKey` | `omniroute/code`, `omniroute/reasoning` |
| OpenClaude (and any tool reading `OPENAI_*`) | `home/dot_zshrc.d/604-openclaude.zsh.tmpl` | `OPENAI_BASE_URL` = same IP URL, `CLAUDE_CODE_USE_OPENAI=1` | `OPENAI_API_KEY` | `omniroute/work` |
| Shell env | `home/dot_zshrc.d/605-omniroute.zsh.tmpl` | - | `OMNIROUTE_API_KEY` | - |
| Hermes | `home/dot_hermes/config.yaml.tmpl` | `model.provider: "custom"`, `model.base_url` and `custom_providers[Omniroute].base_url` = `http://omniroute:20129/v1` | `${OMNIROUTE_API_KEY}` from `~/.hermes/.env` | `agentic` |
| Hindsight server | `home/dot_local/opt/stacks/hindsight/compose.yaml.tmpl` | `HINDSIGHT_API_LLM_PROVIDER: openai`, `HINDSIGHT_API_LLM_BASE_URL: http://omniroute:20129/v1` | `HINDSIGHT_API_LLM_API_KEY` ← `${HINDSIGHT_LLM_API_KEY}` | `for-hindsight` |
| Open WebUI | `home/dot_local/opt/stacks/openwebui/compose.yaml.tmpl` | joins `omniroute-network`; the connection is configured inside the app (no env in compose) | - | - |

- Workstation clients read the key from `home/dot_keys/encrypted_omniroute-key.txt.asc`, switching to `home/dot_keys/encrypted_omniroute-key-zup.txt.asc` when `.settings.workplace` is `"Zup"`. Copy the selection block from `home/dot_zshrc.d/605-omniroute.zsh.tmpl` when adding a client.
- The four workstation clients hard-code the VPS public IP over plain HTTP on port 20129 (Caddy's `http://:20129` listener). The HTTPS name `omniroute-api.fabiosouzadev.mywire.org` exists but no client uses it. Moving these URLs into `home/.chezmoidata/vps/` variables is Phase 2 work (NET-05, HYG-01 in `.planning/phases/02-rede-da-vps-com-caddy-e-tailscale/02-CONTEXT.md`); do not add another hard-coded copy.
- `604-openclaude.zsh.tmpl` exports `OPENAI_BASE_URL`, `OPENAI_API_KEY` and `OPENAI_MODEL` in every zsh session, so any OpenAI-SDK tool started from the shell (aider, ad-hoc scripts) also goes to OmniRoute.
- Model aliases (`reasoning`, `omniroute/coding`, `omniroute/code`, `omniroute/work`, `agentic`, `for-hindsight`) are defined in OmniRoute's state; reuse an existing alias rather than naming an upstream model in a client.
- `home/dot_hermes/config.yaml.tmpl` sets `custom_providers[].key_env` to `${OMNIROUTE_API_KEY}` (an expanded value) where Hermes documents `key_env` as a variable name (`key_env: THETA_API_KEY` in its own example).

**LLM providers called directly (not through OmniRoute):**
- Qwen Code: its own OAuth (`security.auth.selectedType: "qwen-oauth"` in `home/dot_qwen/settings.json.tmpl`).
- aichat (`home/private_dot_config/aichat/config.yaml.tmpl`): local Ollama `http://localhost:11434/v1` (`deepseek-r1:8b`, `deepseek-coder:6.7b-instruct-q4_K_M`, `llama3.1:8b`), Google Gemini `https://generativelanguage.googleapis.com/v1beta` (safety categories set to `BLOCK_NONE`), OpenRouter `https://openrouter.ai/api/v1` (`moonshotai/kimi-dev-72b:free`); `api_key` lines are commented, so keys come from the environment.
- Claude Code Router (`home/dot_claude-code-router/config.json`, plain file; no installer in `home/.chezmoidata/ai_tools.yaml`): OpenRouter free models, Ollama `qwen2.5-coder:1.5b`, Gemini `gemini-2.5-flash`/`gemini-2.5-pro`; keys `${OPENROUTER_API_KEY}`, `${GEMINI_API_KEY}`; router default `gemini,gemini-2.5-flash`, background `ollama,qwen2.5-coder:1.5b`, think/longContext `openrouter,openai/gpt-oss-20b:free`.
- Zup env bridge `home/dot_zshrc.d/504-zup.zsh.tmpl` (renders only when `workplace == "Zup"`): maps `ZUP_*` variables (from the encrypted `home/dot_zshrc.d/encrypted_404-zup-keys.zsh.asc`) to `OLLAMA_API_KEY`, `GITHUB_PERSONAL_ACCESS_TOKEN`, `GH_TOKEN`, `GITHUB_TOKEN`, `GITHUB_COPILOT_TOKEN`, `GEMINI_API_KEY`, `CURSOR_API_KEY`, `OPENCODE_API_KEY`, `OPENROUTER_OPENAI_BASE_URL`, `OPENROUTER_API_KEY`, `SWEEP_TOKEN`, `DEEPSEEK_API_KEY`, `CLOUDFLARE_ACCOUNT_ID`/`CLOUDFLARE_API_TOKEN`/`CLOUDFLARE_API_KEY` (Workers AI), `CLOUDFLARE_GATEWAY_ID`/`CF_AIG_TOKEN` (AI Gateway), `ZAI_API_KEY` with `ZAI_OPENAI_BASE_URL`/`ZAI_ANTHROPIC_BASE_URL` (Zhipu, `open.bigmodel.cn`), `CEREBRAS_API_KEY`/`CEREBRAS_OPENAI_BASE_URL`, `MISTRAL_API_KEY`, `FIREWORKS_API_KEY`, `KILOCODE_API_KEY`, `GITLAB_TOKEN`/`GITLAB_HOST`.
- Personal API keys and GitHub tokens are exported by the encrypted modules `home/dot_zshrc.d/encrypted_300-ai-api-keys.zsh.asc` and `home/dot_zshrc.d/encrypted_405-github-keys.zsh.asc` (contents not inspected).
- Hermes tool backends (`home/dot_hermes/config.yaml.tmpl`): web search `web.backend: exa` (`provider_tier.exa: free`), computer use `computer_use.backend: cua`, image generation `image_gen.provider: openai-codex` with `gpt-image-2-medium`, speech-to-text local Whisper `base` plus OpenAI `whisper-1` settings, `auth.adopt_external_logins: true` (reuses the Codex CLI and Claude Code logins), `auth.codex_login_flow: device_code`.
- `604-openclaude.zsh.tmpl` also carries a commented catalogue (OpenAI, DeepSeek, Gemini, Vertex AI, OpenRouter, Ollama, LM Studio, Together, Groq, OpenCode Zen/Go, Gitlawb, Xiaomi MiMo, Mistral, Azure) with no active effect.

**Agent memory — Hindsight (self-hosted on the VPS):**
- Server `home/dot_local/opt/stacks/hindsight/compose.yaml.tmpl` (`ghcr.io/vectorize-io/hindsight:1.2.3`): API (dataplane) on `8888`, control plane (dashboard) on `9999`, both `expose`d only. Storage is PostgreSQL + pgvector — `HINDSIGHT_API_DATABASE_BACKEND: postgresql`, `HINDSIGHT_API_DATABASE_URL` → `postgres:5432/hindsight`, `HINDSIGHT_API_VECTOR_EXTENSION: pgvector` — not Qdrant. LLM through OmniRoute (table above), `HINDSIGHT_API_LLM_MAX_CONCURRENT: 32`, `HINDSIGHT_API_LLM_MAX_RETRIES: 5`, `HINDSIGHT_API_LLM_TIMEOUT: 300`. No embedding-provider variable is set.
  - MCP: `HINDSIGHT_API_MCP_ENABLED: "true"`, `HINDSIGHT_API_MCP_STATELESS: "true"`, tools limited to `retain,recall,reflect` (`HINDSIGHT_API_MCP_ENABLED_TOOLS`). `HINDSIGHT_API_MCP_INSTRUCTIONS` declares three banks: `personal`, `coding-agent::{gitProject}`, `hermes`.
  - Retain: generic `HINDSIGHT_API_RETAIN_MISSION` (bank-specific missions belong at bank level), `HINDSIGHT_API_RETAIN_EXTRACTION_MODE: concise`. Ops: `HINDSIGHT_API_AUDIT_LOG_ENABLED: "true"`, `HINDSIGHT_API_LOG_LEVEL: debug`, `HINDSIGHT_API_WORKER_ID: hindsight-vps`, `shm_size: 1g`, `no-new-privileges`; the healthcheck block is commented out.
  - Env names from `.env` (`home/dot_local/opt/stacks/hindsight/encrypted_dot_env.asc`): `HINDSIGHT_API_TENANT_API_KEY`, `HINDSIGHT_POSTGRES_PASSWORD`, `HINDSIGHT_LLM_API_KEY`, `HINDSIGHT_API_MCP_AUTH_TOKEN`.
  - Networks: `hindsight-network` (created here), `postgres-network`, `edge-network`. `omniroute-network` is declared but not attached; OmniRoute is reached over `edge-network`.
- Ingress (`home/dot_local/opt/stacks/caddy/Caddyfile.tmpl`): sites `hindsight.fabiosouzadev.mywire.org`, `hindsight-fabiosouzadev.publicvm.com`, `hindsight.fabiosouzadev.remotewire.net`, `hindsight.fabiosouzadev.ooguy.com` and `http://:9999`. `handle /v1/*` and `handle /mcp/*` go to `hindsight:8888`; the catch-all `handle` goes to `hindsight:9999`. This is Phase 2 decision D-09 (commit `12bdda1`) and it is live on the VPS: `/v1/...` answers JSON and the bank `coding-agent::chezmoi` receives writes. Put any new API prefix in its own `handle` block above the catch-all.
- Coding-agent clients (workstations):
  - Shared config `home/dot_hindsight/coding-agent.json.tmpl` → `~/.hindsight/coding-agent.json`: `serverMode: self-hosted`, `apiUrl: https://hindsight.fabiosouzadev.mywire.org`, `apiToken` from `home/dot_keys/encrypted_hindsight-key.txt.asc`, `dynamicBankId: true` with `bankIdTemplate: coding-agent::{gitProject}`, `retainTags: [source:coding-agent]`, `manageBankConfig`, `observationScopes: shared`, `autoReflect` (`reflectBudget: high`), page refresh every 10 turns and by cron `0 3 * * *`, `autoSeed` (`seedLimit: 300`), `codebaseSurvey` (`surveyModel: haiku`, `surveyBudgetUsd: 2`, refresh every 20 commits), `retainSessions`, `maxParallelRetains: 5`, `autoUpdate`, `logLevel: debug`. The plugin calls `/v1/default/banks/...` and `/v1/version`.
  - Runtime: npm package `@vectorize-io/hindsight-coding-agents` (`features.ai.harness_tools`), whose files the configs expect under `~/.hindsight/coding-agents/dist/`. The installer entry in `home/.chezmoidata/ai_tools.yaml` does not run the package's `install all` step (see `STACK.md`, AI harness gotchas).
  - Claude Code (`home/dot_claude/settings.json.tmpl`): hooks `SessionStart` → `claude-sessionstart-hook.js` (30 s), `UserPromptSubmit` → `claude-hook.js` (30 s), `Stop` → `claude-stop-hook.js` (60 s).
  - Qwen Code (`home/dot_qwen/settings.json.tmpl`): the same three hooks (`qwen-sessionstart-hook.js`, `qwen-hook.js`, `qwen-stop-hook.js`) plus `mcpServers.hindsight` → `mcp-server.js` with `HINDSIGHT_MCP_HARNESS=qwen-code`.
  - Codex (`home/dot_codex/private_config.toml.tmpl`): `[mcp_servers.hindsight]` → `mcp-server.js` with `HINDSIGHT_MCP_HARNESS=codex`, `[features] hooks = true`; the hooks themselves live in `~/.codex/hooks.json` (not in the repo; their hashes are pinned under `[hooks.state]`).
  - OpenCode (`home/private_dot_config/opencode/opencode.json.tmpl`): `plugin` entry pointing at the `coding-agents` directory.
  - All four use absolute paths under `/home/fabio.souza/` instead of `{{ .chezmoi.homeDir }}`; on any other machine the hook and MCP commands point at files that do not exist. Template new paths from `.chezmoi.homeDir`.
- Hermes client: `home/dot_hermes/hindsight/private_config.json.tmpl` → `~/.hermes/hindsight/config.json`: `mode: local_external`, `api_url: http://hindsight:8888` (over `hindsight-network`), `bank_id: hermes-bank`, `recall_budget: mid`, `memory_mode: hybrid`, `auto_retain`/`auto_recall`/`retain_async`, tags `agent:hermes`, `scope:hermes`, `retain_source: hermes-agent`. The server's MCP instructions call the Hermes bank `hermes`, not `hermes-bank`; align both when touching either file. The plaintext `home/dot_hermes/config.yaml.tmpl` sets no `memory.provider`.
- Status (D-10, pending): the git seed has not run — `hindsight_sync_status` reports `gitlogPresent: false` — and there are no knowledge pages yet. `AGENTS.md` still describes the D-09 fix as pending; it is applied. The remaining check before relying on seeded git history is `gitlogPresent: true`.

**Personal agent — Hermes (self-hosted on the VPS):**
- Stack `home/dot_local/opt/stacks/hermes/compose.yaml.tmpl`: `nousresearch/hermes-agent:v0.23.6`, `command: [gateway, run]`, gateway API `8642` and dashboard `9119` (`HERMES_DASHBOARD=1`), `env_file: {{ .chezmoi.homeDir }}/.hermes/.env` (source `home/dot_hermes/encrypted_private_dot_env.asc`), volumes `~/.hermes` → `/opt/data` and `~/.camofox/cookies` read-only, env `PUID`/`PGID` from `.chezmoi.uid`/`.chezmoi.gid`, `OMNIROUTE_BASE_URL=http://omniroute:20129/v1`, `CAMOFOX_URL=http://camofox:9377`; networks `edge-network`, `hindsight-network`, `camofox-network`; limits 4 GB / 2 CPUs, `shm_size: 1g`.
- Config `home/dot_hermes/config.yaml.tmpl` is the upstream v0.23.6 example (`_config_version: 56`) with local values: model/provider (above), `kanban.review_dispatch`, `terminal.backend: "local"`, tool-loop guardrails, compression, `streaming.enabled: false`, `platform_toolsets` presets for cli/telegram/discord/whatsapp/slack/signal, `telemetry.shared_metrics.enabled/send: true`, `updates.check: true`. No `mcp_servers`, `platforms`, `browser.cloud_provider` or `dashboard` block is active; those exist only as comments. Messaging-platform settings, if any, sit in the encrypted `.env`.
- Matrix: a Matrix recovery key is stored at `home/dot_hermes/encrypted_private_matrix-recovery-key.txt.asc`, and Hermes/Synapse changes are committed together (for example `24696fa`, `b27a087`), which points to the self-hosted Synapse as the homeserver Hermes uses for Matrix.
- Email: Himalaya config `home/dot_hermes/home/dot_config/himalaya/config.toml.tmpl` (Gmail IMAP `imap.gmail.com:993`, SMTP `smtp.gmail.com:465`; the password command reads `GMAIL_APP_PASSWORD` from `/opt/data/.env` at runtime).
- Google: an OAuth token file is stored encrypted at `home/dot_hermes/encrypted_private_google_token.json.asc`.
- Skill: `home/dot_hermes/skills/devops/linkedin-camofox-cookie-import/SKILL.md.tmpl` (LinkedIn cookie import and export through the CamoFox REST API).
- Host helpers: `home/dot_zshrc.d/606-hermes.zsh.tmpl` (`hermes-gateway-*` aliases call `sudo systemctl … hermes-gateway.service`, a unit that is not in this repo; `hermes-logs` tails `~/.hermes/logs/gateway.log`; `hermes-sync-*` wrap `home/dot_local/bin/executable_hermes-sync`) and the unused user unit `home/private_dot_config/private_systemd/private_user/hermes-dashboard.service.tmpl`.

**Browser automation — CamoFox (self-hosted on the VPS):**
- Stack `home/dot_local/opt/stacks/camofox/compose.yaml.tmpl` (`ghcr.io/jo-inc/camofox-browser:1.19.0`): REST API `9377`, noVNC `6080`, VNC `5901→5900`, all published on the host with `ports`; network `camofox-network` only (no `edge-network`, no Caddy site); env `CAMOFOX_BIND_HOST=0.0.0.0`, `ENABLE_VNC=1`, `VNC_BIND=0.0.0.0`, `VNC_RESOLUTION`, `CAMOFOX_CRASH_REPORT_ENABLED=true`, cookie/profile/trace dirs; `.env` from `home/dot_local/opt/stacks/camofox/encrypted_dot_env.asc`; bind mounts `~/.camofox/{profiles,cookies,traces}`; limits 3 GB / 2 CPUs, `shm_size: 2g`; healthcheck `curl -f http://localhost:9377/health`.
- Consumers: Hermes (`CAMOFOX_URL`), and the LinkedIn skill, which calls `/sessions/{userId}/cookies`, `/sessions/{userId}/storage_state`, `/tabs` and `/vnc/status` with `Authorization: Bearer $CAMOFOX_API_KEY`. Cookie seed: `home/dot_camofox/cookies/encrypted_linkedin.txt.asc` → `~/.camofox/cookies/linkedin.txt`.
- A second, host-level install exists: `home/.chezmoiscripts/vps/run_once_after_532-install-camofox.sh.tmpl` (`npm install camofox-browser@latest` in `~/camofox`, `camofox.service` not in the repo).

**Knowledge base — OpenKnowledge (self-hosted on the VPS):**
- Stack `home/dot_local/opt/stacks/openknowledge/`: local image built from `Dockerfile` (`node:24-slim`, git, openssh-client, `npm install -g @inkeep/open-knowledge`). `entrypoint.sh` installs the deploy key, clones `git@codeberg.org:fabiosouzadev/my-knowledge.git` into `/data` on first boot (migrating an HTTPS remote to SSH), checks `git ls-remote origin HEAD`, runs `ok init --no-mcp --no-skills` once, then `exec ok start`.
- Env: `OK_ALLOW_EXTERNAL: "1"`, `OK_EXTERNAL_URL: "https://ok.fabiosouzadev.mywire.org"`, `TZ`, `GIT_USER_NAME`, `GIT_USER_EMAIL`. Docker secrets `codeberg_deploy_key` and `codeberg_known_hosts` from `home/dot_local/opt/stacks/openknowledge/secrets/encrypted_*` (3 files). Volume `openknowledge-data`; networks `openknowledge-network`, `edge-network`.
- Local MCP client: Devin `home/dot_devin/mcp_config.json.tmpl` server `open-knowledge` (stdio, `node …/@inkeep/open-knowledge/dist/cli.mjs mcp --no-bundle-proxy` from a hard-coded Windows npm path, `OK_BUNDLE_PROXY=0`, `NODE_TLS_REJECT_UNAUTHORIZED=0`). mise installs `npm:@inkeep/open-knowledge` on workstations.

**Chat — Synapse (Matrix) and Open WebUI (self-hosted on the VPS):**
- Synapse `home/dot_local/opt/stacks/synapse/` (`ghcr.io/element-hq/synapse:sha-5e78aad`, `SYNAPSE_REPORT_STATS: "no"`): `server_name` and `public_baseurl` are `matrix.fabiosouzadev.mywire.org` — this is the Matrix identity, so changing the domain breaks user IDs. Listener 8008 serves `client` and `federation` with `x_forwarded: true`. Database `synapse` via `psycopg2` at `postgres:5432` (`cp_min 5`, `cp_max 10`). `homeserver.yaml.tmpl` injects four secrets at render time with `include … | decrypt` (`encrypted_postgres-key.txt.asc`, `encrypted_registration-shared-secret-key.txt.asc`, `encrypted_macaroon-secret-key.txt.asc`, `encrypted_form-secret-key.txt.asc`); signing key `data/encrypted_matrix.fabiosouzadev.mywire.org.signing.key.asc`; `trusted_key_servers: matrix.org`; URL previews on with private ranges blacklisted; media store `/data/media_store`, `max_upload_size: 50M`; console logging from `data/matrix.fabiosouzadev.mywire.org.log.config.tmpl`. Signing keys and log configs for two older server names (`matrix-fabiosouzadev.duckdns.org`, `matrixfabiosouzadev.duckdns.org`) remain in `data/` unreferenced.
- Open WebUI `home/dot_local/opt/stacks/openwebui/compose.yaml.tmpl` (`ghcr.io/open-webui/open-webui:v0.13.0`): port 8080, volume `openwebui_data`, networks `edge-network` + `omniroute-network`. The zsh alias `ollama-ui` in `home/dot_zshrc.d/311-ollama.zsh.tmpl` runs a separate local `ghcr.io/open-webui/open-webui:main` with `--network=host` against local Ollama.

**Front door — Caddy on the VPS (`home/dot_local/opt/stacks/caddy/Caddyfile.tmpl`):**

| Site addresses | Upstream |
|----------------|----------|
| `uptime.fabiosouzadev.mywire.org`, `http://:3001` | `uptime-kuma:3001` |
| `qdrant.fabiosouzadev.mywire.org`, `qdrant.fabiosouzadev.ooguy.com`, `http://:6333` | `qdrant:6333` |
| `matrix.fabiosouzadev.mywire.org`, `matrix-fabiosouzadev.duckdns.org`, `http://:8008` | `synapse:8008` |
| `chat.fabiosouzadev.mywire.org`, `chat-fabiosouzadev.duckdns.org`, `http://:8084` | `openwebui:8080` |
| `ok.fabiosouzadev.mywire.org`, `ok.fabiosouzadev.ooguy.com`, `notes-fabiosouzadev.duckdns.org`, `http://:8085` | `openknowledge:8080` |
| `hermes-api.fabiosouzadev.mywire.org`, `hermes-api.fabiosouzadev.ooguy.com`, `http://:8642` | `hermes:8642` (300 s read/write timeouts) |
| `hermes.fabiosouzadev.mywire.org`, `hermes.fabiosouzadev.ooguy.com`, `http://:9119` | `hermes:9119` |
| `hindsight.fabiosouzadev.mywire.org`, `hindsight-fabiosouzadev.publicvm.com`, `hindsight.fabiosouzadev.remotewire.net`, `hindsight.fabiosouzadev.ooguy.com`, `http://:9999` | `/v1/*`, `/mcp/*` → `hindsight:8888`; rest → `hindsight:9999` |
| `omniroute.fabiosouzadev.mywire.org`, `omniroute.fabiosouzadev.ooguy.com`, `omniroute-fabiosouzadev.duckdns.org`, `http://:20128` | `omniroute:20128` |
| `omniroute-api.fabiosouzadev.mywire.org`, `http://:20129` | `omniroute:20129` |
| `http://:20132` | `omniroute:20132` (live WS; no hostname) |

- Every site does `import common`: `encode zstd gzip`, drops `Server`, sets `X-Content-Type-Options nosniff`, `X-Frame-Options "DENY"`, `Referrer-Policy "strict-origin-when-cross-origin"`, JSON access log to stdout. Named sites get Caddy's automatic HTTPS (default ACME issuers, no global options block, state in the `caddy_data` volume); `http://:<port>` sites are plain HTTP on host ports published by `home/dot_local/opt/stacks/caddy/compose.yaml.tmpl`.
- Not behind Caddy: CamoFox, Dockge (`5001`), Ollama, Postgres, Redis.
- To add a service: join it to `edge-network`, use `expose` instead of `ports`, and add a site block with `import common`. Phase 2 (D-01 to D-05 in `02-CONTEXT.md`) removes the `http://:<port>` listeners and moves the dashboards to the tailnet; do not add new raw-port listeners.
- `home/.chezmoitemplates/common/caddyfile_hermes` is an older host-Caddy snippet (`/hermes*` → `127.0.0.1:<port>`) that nothing includes.

**MCP servers configured in client tools:**

| Client | File | Server | Transport |
|--------|------|--------|-----------|
| Qwen Code | `home/dot_qwen/settings.json.tmpl` | `hindsight` (local `mcp-server.js`) | stdio |
| Codex | `home/dot_codex/private_config.toml.tmpl` | `hindsight` (local `mcp-server.js`) | stdio |
| Devin | `home/dot_devin/mcp_config.json.tmpl` | `open-knowledge` (local OpenKnowledge CLI) | stdio |
| Devin | same | `iuclick` (`npx -y @ai-stack-fn7/mcp-servers@0.1.26 iuclick --stdio`, pulled from an internal Itaú npm registry; `IUCLICK_TOKEN` and `IUCLICK_COOKIES` empty; `NODE_TLS_REJECT_UNAUTHORIZED=0`, `npm_config_strict_ssl=false`) | stdio |
| Devin | same | `bulk-metadata-edit` (internal Itaú agent gateway URL; `oauthClientId` from `home/dot_keys/encrypted_bulk-metadata-edit-key.txt.asc`) | http + OAuth |
| Claude Code | `home/dot_claude/settings.json.tmpl` | Composio plugin (`enabledPlugins` `composio@composio`) | plugin |

- Hindsight also serves MCP itself at `/mcp/*` (stateless HTTP); no tracked client points at it. Qwen Code and Codex use the local `coding-agents` MCP server (`mcp-server.js`, configured by `~/.hindsight/coding-agent.json`); Claude Code and OpenCode use hooks and a plugin.
- `home/dot_devin/mcp_config.json.tmpl` appears in no exclusion list (not even the Omarchy or Itaú blocks), so every machine gets it, hard-coded Windows path included.

**Source hosting, release APIs and developer services:**
- Codeberg: `origin` of this repo (`https://codeberg.org/fabiosouzadev/dotfiles.git`), CI host (Forgejo Actions), and the OpenKnowledge content repo `fabiosouzadev/my-knowledge` (SSH deploy key). On Itaú machines git authenticates to Codeberg through Git Credential Manager (`credential "https://codeberg.org"` `provider = generic` in `home/private_dot_config/git/config.itau.inc.tmpl`). The `README.md` quick start `chezmoi init --apply fabiosouzadev` resolves to chezmoi's default host, `github.com/fabiosouzadev/dotfiles`, not Codeberg.
- GitHub:
  - Repos from `home/.chezmoidata/repos.json`, cloned by `home/.chezmoiscripts/unix/run_onchange_after_605-clone-my-repos.sh.tmpl`: personal over SSH (`personal`, `polybar-themes`, `wallpapers`, `kickstart.nvim`, `neovim` → `~/.config/nvim`) and "other" over HTTPS (LazyVim starter, kickstart.nvim, LazyVim).
  - Release discovery: `github_latest_tag OWNER/REPO` in `home/.chezmoitemplates/common/script_release_helpers` (`api.github.com/repos/<repo>/releases/latest`, parsed with jq, tag format validated; optional `GITHUB_TOKEN` sent only as an `Authorization` header) for lazygit, atuin and Ollama. On a curl/HTTP failure the function logs an error but returns `0` with empty output (line 159), so `X=$(github_latest_tag …) || exit 1` continues with an empty tag; `gitlab_latest_tag` returns `1`. The managed-machine branch of `home/.chezmoiscripts/linux/run_once_before_224-compile-tmux.tmpl` still parses the API with `curl | grep | sed`; `home/.chezmoiscripts/windows/run_once_after_530-install-idea-community.ps1.tmpl` uses `Invoke-RestMethod`.
  - Direct downloads: `releases/latest/download` (wakatime-cli), pinned release URLs (Ollama, `.deb` files), zinit `gh-r` binaries, chezmoi externals (`home/.chezmoiexternals/`), `gh` CLI (`github-cli` package).
- GitLab: `glab` from GitLab releases (`home/.chezmoiscripts/unix/run_once_after_528-install-glab.sh.tmpl` via `gitlab_latest_tag 34675721`; `home/.chezmoiscripts/windows/run_once_after_528-install-glab.ps1.tmpl` via `Invoke-RestMethod`, which also sets a user-level `GITLAB_HOST`). Config `home/private_dot_config/glab-cli/private_config.yml.tmpl`: hosts `gitlab.com` and the Zup client's self-hosted GitLab (token from `home/private_dot_config/glab-cli/encrypted_zup_token.txt.asc`), `git_protocol: ssh`, `telemetry: true`.
- WakaTime: `home/private_dot_wakatime.cfg.tmpl` (`api_key` from `home/dot_keys/encrypted_wakatime-key.txt.asc`), wakatime-cli from GitHub releases (`home/.chezmoiscripts/unix/run_once_after_534-install-wakatime-cli.sh.tmpl`), zinit `sobolevn/wakatime-zsh-plugin`, OpenCode plugin `opencode-wakatime`.
- Atuin: `home/private_dot_config/private_atuin/private_config.toml.tmpl` (`auto_sync = true`, `[sync] records = true`, `[dotfiles] enabled = true`); `sync_address` is commented, so the default server `https://api.atuin.sh` is used.
- Composio: installer `https://composio.dev/install` (flag `composio.install` = not VPS + `features.hermes.enabled` + `features.hermes.composio.enabled`) and the Claude plugin `composio@composio`. `home/dot_zshrc.d/312-source-composio.zsh.tmpl` adds `~/.composio` to `PATH` only on the VPS, where the installer is skipped.
- Bitwarden: `rbw` config `home/private_dot_config/rbw/config.json` (default bitwarden.com endpoints, `lock_timeout` and `sync_interval` 3600); desktop apps via winget/cask.
- CodeRabbit: only `home/private_dot_coderabbit/encrypted_private_auth.json.asc` remains; there is no installer.
- Cursor CLI (`https://cursor.com/install`), Spec Kit (`git+https://github.com/github/spec-kit.git` via `uv tool install`).

**Apply-time installers and downloads:**
- Piped installers run without checksum verification: `https://mise.run`, `https://tailscale.com/install.sh`, `https://install.determinate.systems/nix` (plus devenv from `nixpkgs-unstable` and the `devenv.cachix.org` substituter), `https://ollama.com/install.sh` (Ollama root mode), `https://cursor.com/install`, `https://get.scoop.sh`, and every `ai_tools.curl` URL (`aider.chat`, `claude.ai`, `cli.kiro.dev`, `bob.ibm.com`, the kimchi GitHub release, the beads raw GitHub script, `herdr.dev`, `composio.dev`, `antigravity.google`, `pi.dev`).
- Package repositories: the Cloudsmith Caddy apt repo (VPS), Ubuntu third-party apt sources in `home/.chezmoidata/linux/packages/ubuntu.json` (Antigravity, Brave beta/nightly, Mozilla, Google Chrome, Signal, Microsoft VS Code, VSCodium, Tailscale) and PPAs (`xtradeb/apps`, `mkasberg/ghostty-ubuntu`), AUR via paru/yay, Homebrew taps, MacPorts, winget, Scoop buckets.
- Only `ci/bootstrap-tools.sh` and the jq fallback in `common/script_release_helpers` verify SHA-256. When adding an installer, prefer a pinned release URL plus a checksum in the same style.

**Workplace integrations:**
- Zup (WSL laptop, `workplace == "Zup"`): the env bridge above; the Zup client's self-hosted GitLab (glab + SSH repos listed under `repos.work.workplaces[Zup]`, cloned only when `profile == "work"`); AWS SSO profile `home/dot_aws/private_config.tmpl` (`ViewOnlyAccess`, `us-east-1`) with credentials in `home/dot_aws/encrypted_private_credentials.asc`; a Maven mirror pointing at an AWS CodeArtifact repository (`home/dot_m2/settings.xml.tmpl`, `<mirrorOf>*</mirrorOf>`); a worker token `home/private_dot_zup-worker/encrypted_token.txt.asc`; the Zup OmniRoute key; `bobibm` blocked; Tailscale and Nix skipped.
- Itaú (Windows, `workplace == "Itau"`): git identity, `http.sslVerify = false`, git-lfs filters and Codeberg credentials in `home/private_dot_config/git/config.itau.inc.tmpl`; the Devin MCP servers `iuclick` and `bulk-metadata-edit` above; GPG from `PATH`.

**DNS, networking and hosting providers:**
- Oracle Cloud (Always Free) hosts the VPS. Its VCN security list is the provider firewall, edited by hand in the console; `home/.chezmoiscripts/vps/run_once_after_530-install-caddy.sh.tmpl` prints a reminder to open 80/443 there.
- Dynamic DNS names used for the VPS:
  - Primary: `*.fabiosouzadev.mywire.org` (also the Matrix `server_name`).
  - Aliases: `*.fabiosouzadev.ooguy.com`, `*-fabiosouzadev.duckdns.org` (DuckDNS), `hindsight-fabiosouzadev.publicvm.com`, `hindsight.fabiosouzadev.remotewire.net`.
  - `fabiosouzadev.duckdns.org` is the Termux SSH target (`termux.ssh.vps_host` in `home/.chezmoidata/termux/data.yaml`); `fabiosouzadev.mytunnel.org` has pinned host keys in `home/private_dot_ssh/private_known_hosts.tmpl`, next to the VPS IPs.
  - Nothing in the repo updates DNS records (no ddclient, DuckDNS updater or cron); updates happen outside it. Phase 2 HYG-01 moves domain and host into `home/.chezmoidata/vps/` variables and keeps `fabiosouzadev.mywire.org`.
- Tailscale: installed on Linux hosts with `tailscaled` enabled (`home/.chezmoiscripts/unix/run_once_after_556-configure-tailscale.sh.tmpl`, not on Zup), on Termux with the daemon started in the background (`home/.chezmoiscripts/termux/run_once_after_101-termux-tailscale.sh.tmpl`), and on macOS as a MacPorts package; `tailscale up` is always manual. No service binds to the tailnet yet: the Caddyfile has no `*.ts.net` site (Phase 2 D-05 plans one `*.ts.net` name with one port per dashboard).

## Data Storage

**Databases:**
- PostgreSQL 18 + pgvector — `home/dot_local/opt/stacks/postgres/compose.yaml.tmpl` (`pgvector/pgvector:pg18`): admin DB and user `admin` (`POSTGRES_ADMIN_PASSWORD`), healthcheck `pg_isready -U admin -d admin`, volume `postgres_data` → `/var/lib/postgresql`, `no-new-privileges`, network `postgres-network` only (`edge-network` is declared but not attached).
  - `home/dot_local/opt/stacks/postgres/init-databases.sh` (mounted into `/docker-entrypoint-initdb.d/`) creates user + database `hindsight` with `CREATE EXTENSION IF NOT EXISTS vector`, and user + database `synapse` with `TEMPLATE template0`, `LC_COLLATE`/`LC_CTYPE` `'C'`; passwords from `HINDSIGHT_POSTGRES_PASSWORD` and `SYNAPSE_POSTGRES_PASSWORD`.
  - Clients: Hindsight (`HINDSIGHT_API_DATABASE_URL`) and Synapse (`database.args` in `home/dot_local/opt/stacks/synapse/data/homeserver.yaml.tmpl`).
  - To add a database: append a block to `init-databases.sh`. Init scripts run only on an empty volume, so an existing deployment needs the same SQL run once by hand.
- Qdrant — `home/dot_local/opt/stacks/qdrant/compose.yaml.tmpl` (`qdrant/qdrant:v1.20`, `restart: always`): HTTP 6333, gRPC 6334, `QDRANT__SERVICE__API_KEY`, `QDRANT__LOG_LEVEL=DEBUG`, volume `qdrant_data`, networks `qdrant-network` + `edge-network`. Only client: OmniRoute (collection `omniroute-memory`). Hindsight does not use it.
- Redis — `home/dot_local/opt/stacks/redis/compose.yaml.tmpl` (`redis:8.6.5-alpine`): `--save 60 1`, `--appendonly yes`, `--maxmemory 512mb`, `--maxmemory-policy allkeys-lru`, `--databases 16`, volume `redis-data`, healthcheck `redis-cli ping`, network `redis-network` only. Only client: OmniRoute (`redis://redis:6379/0` for quota and cache).
- SQLite inside apps: OmniRoute `storage.sqlite` (+ WAL/SHM) in `~/.local/opt/stacks/omniroute/data`; Hermes `state.db` and `kanban.db` in `~/.hermes` (`database.journal_mode: "wal"`).

**File Storage:**
- Local disk and Docker volumes only; no object storage.
  - Named volumes: `caddy_data`, `caddy_config`, `postgres_data`, `qdrant_data`, `redis-data`, `openwebui_data`, `openknowledge-data`, `ollama_data`.
  - Bind mounts: `~/.local/opt/stacks/omniroute/data` → `/app/data`; `~/.local/opt/stacks/synapse/data` → `/data` (homeserver config, signing key, media store); `~/.hermes` → `/opt/data`; `~/.camofox/{profiles,cookies,traces}`; `~/.local/share/apps/dockge` → `/app/data`; Uptime Kuma `/home/ubuntu/.local/share/apps/uptime-kuma` (hard-coded path, not `{{ .chezmoi.homeDir }}`); Dockge also mounts `/home/ubuntu/.hermes` read-only and the stacks dir at the same path.
- Git-backed content: OpenKnowledge `/data` is a clone of the Codeberg repo `my-knowledge`.
- Backups: no backup job or off-site copy of databases or volumes. Two host tools copy selected state into the repo with `chezmoi add --encrypt` (the user then commits and pushes):
  - `home/dot_local/bin/executable_omniroute-sync` (VPS only): exports the configuration tables listed in `SEMANTIC_TABLES` from `storage.sqlite` (provider connections and nodes, combos, API keys, limits, quotas, proxies, relay tokens, webhooks, plugins, cloud-agent credentials, agent-bridge state, skills, tiers) to `restore/config.sql` plus a manifest, adds them and `.env` encrypted, and restores them with a safe container stop on `pull`. Call history, logs and caches are not exported.
  - `home/dot_local/bin/executable_hermes-sync` (VPS only): adds `.env`, `auth.json`, `gmail_app_password.txt`, `memories/USER.md` and `memories/MEMORY.md` from `~/.hermes`; it also generates `sync/manifest.json`, `sync/kanban-config.sql` and `sync/skills-manifest.tsv` but does not add them, and `state.db`, sessions and logs stay out by design. Of these, only `home/dot_hermes/encrypted_private_dot_env.asc` is in the repo.
  - Both scripts' comments say "age"; the actual encryption is chezmoi's GPG. Database and volume backups (restic to Backblaze B2) are planned in `.planning/PROJECT.md` (A6).

**Caching:**
- Redis (OmniRoute quota/rate-limit state and cache).
- Ollama model stores: `~/.ollama` on hosts, `ollama_data` volume on the VPS.

## Authentication & Identity

**Auth Provider:**
- No central identity provider. Each integration carries its own credential, delivered by chezmoi:
  - Secret delivery is GPG (`encryption: gpg`, one `gpg.recipient` in `home/.chezmoi.yaml.tmpl`) in two forms: whole files `encrypted_*.asc` decrypted to their target path on apply, and values inlined into rendered templates with `{{ include (joinPath .chezmoi.sourceDir …) | decrypt | trim }}`.
  - Key files in `home/dot_keys/` (decrypted copies also land in `~/.keys/`):

| File | Consumed by |
|------|-------------|
| `encrypted_omniroute-key.txt.asc` | `home/dot_claude/settings.json.tmpl`, `home/dot_codex/auth.json.tmpl`, `home/private_dot_config/opencode/opencode.json.tmpl`, `home/dot_zshrc.d/604-openclaude.zsh.tmpl`, `home/dot_zshrc.d/605-omniroute.zsh.tmpl` |
| `encrypted_omniroute-key-zup.txt.asc` | the same five, when `workplace == "Zup"` |
| `encrypted_hindsight-key.txt.asc` | `home/dot_hindsight/coding-agent.json.tmpl` (`apiToken`) |
| `encrypted_wakatime-key.txt.asc` | `home/private_dot_wakatime.cfg.tmpl` |
| `encrypted_bulk-metadata-edit-key.txt.asc` | `home/dot_devin/mcp_config.json.tmpl` (`oauthClientId`) |

  - OAuth and device flows whose tokens live outside the repo: Qwen OAuth, Hermes (`codex_login_flow: device_code`, `adopt_external_logins`), the Devin `bulk-metadata-edit` OAuth, `gh auth`, AWS SSO, Git Credential Manager for Codeberg on Itaú.
  - SSH: private keys `home/private_dot_ssh/encrypted_private_id_ed25519_{personal,vps,zup,itau}.asc` and `encrypted_private_readonly_ssh-key-oracle-dev-2.key.asc` (+ `.pub` files); per-identity `core.sshCommand` in `home/private_dot_config/git/config.{personal-ssh,vps,zup}.inc.tmpl`; `home/private_dot_ssh/private_known_hosts.tmpl` pins GitHub and VPS host keys. No `~/.ssh/config` is managed, so the `vps` host alias used by the Termux aliases (`ssh vps`) must be defined locally.
  - Git identity and signing: `home/private_dot_config/git/config.tmpl` sets `commit.gpgsign` and `tag.gpgSign` with `gpg.program = {{ .gpg.program }}` and includes exactly one identity file: Zup (`config.zup.inc`, plus `config.personal-ssh.inc` for the personal/others workspaces and the chezmoi source dir), Itaú (`config.itau.inc`), VPS (`config.vps.inc`), otherwise `config.personal.inc`. `config.agents.inc.tmpl` defines an "Agentic" identity that `config.tmpl` never includes.
  - Matrix: Synapse registration-shared, macaroon and form secrets (above); the Hermes Matrix recovery key.
  - Hermes messaging-platform and app credentials sit in `~/.hermes/.env` / `~/.hermes/auth.json` (encrypted or outside the repo).

## Monitoring & Observability

**Error Tracking:**
- None (no Sentry or similar). CamoFox sends crash reports upstream (`CAMOFOX_CRASH_REPORT_ENABLED=true`).

**Logs:**
- Containers log to stdout (`docker logs <name>`): Caddy JSON access logs (`(common)` snippet), OmniRoute (`APP_LOG_LEVEL=debug`), Hindsight (`HINDSIGHT_API_LOG_LEVEL: debug`, plus the audit log), Qdrant (`DEBUG`), Synapse (console handler at `INFO`), Redis (`--loglevel warning`). Hermes also writes `~/.hermes/logs/gateway.log` (alias `hermes-logs`).
- systemd user units log to the journal (`StandardOutput=journal`), which matters only where those units actually run.
- The Termux alias `vps-logs` (`home/dot_zshrc.d/termux.zsh.tmpl`) runs `journalctl -u omniroute -f`, but on the VPS OmniRoute is the `omniroute` container; use `docker logs -f omniroute`.
- The Hindsight coding-agent client runs with `logLevel: debug`.

**Health and uptime:**
- Uptime Kuma `home/dot_local/opt/stacks/uptime-kuma/compose.yaml.tmpl` (`louislam/uptime-kuma:2`): publishes `3001:3001` itself while Caddy also publishes host port 3001 (conflict, item M3), mounts `/var/run/docker.sock`, joins `edge-network`; Caddy site `uptime.fabiosouzadev.mywire.org`. Monitors live in its data dir, not in the repo.
- Compose healthchecks: OmniRoute (`node healthcheck.mjs`), Postgres (`pg_isready`), Redis (`redis-cli ping`), Synapse (`curl -fSs http://localhost:8008/health`), CamoFox (`curl -f http://localhost:9377/health`). Hindsight's is commented out; Caddy, Hermes, Qdrant, Open WebUI, OpenKnowledge, Ollama, Uptime Kuma and Dockge have none.
- Termux helper `vps-status` checks `http://localhost:20128/health` over SSH.

**Outbound telemetry:**
- Hermes shared metrics (`telemetry.shared_metrics.enabled: true`, `send: true`; default Nous Research endpoint), glab (`telemetry: true`), CamoFox crash reports, WakaTime heartbeats, Atuin history sync, Synapse stats off (`report_stats: false`, `SYNAPSE_REPORT_STATS: "no"`).

## CI/CD & Deployment

**Hosting:**
- Workstations: chezmoi applies from the local source dir (`chezmoi update` = `git pull` + apply).
- VPS (Oracle Cloud): `chezmoi apply` renders the stacks into `~/.local/opt/stacks/<name>/` and Dockge manages them (`DOCKGE_STACKS_DIR`). Docker networks, which must exist before the stacks that reference them:

| Network | Created by | Members |
|---------|------------|---------|
| `edge-network` | by hand: `docker network create edge-network` (the comment in `caddy/compose.yaml.tmpl` says `edge`) | caddy, hermes, hindsight, ollama, omniroute, openknowledge, openwebui, qdrant, synapse, uptime-kuma |
| `postgres-network` | postgres stack | postgres, hindsight, synapse |
| `redis-network` | redis stack | redis, omniroute |
| `qdrant-network` | qdrant stack | qdrant, omniroute |
| `omniroute-network` | omniroute stack | omniroute, openwebui |
| `hindsight-network` | hindsight stack | hindsight, hermes |
| `camofox-network` | camofox stack | camofox, hermes |
| `synapse-network` | synapse stack | synapse |
| `openknowledge-network` | openknowledge stack | openknowledge |

  - Start order that satisfies the external references: create `edge-network` → postgres, redis, qdrant, camofox → hindsight, omniroute, synapse → hermes, openwebui. Caddy only needs `edge-network` (upstreams resolve per request); Dockge uses its default compose network.
  - Host ports: Caddy publishes 80, 443, 443/udp and 3001, 6333, 8008, 8084, 8085, 8642, 9119, 9999, 20128, 20129, 20132. Outside Caddy, CamoFox publishes 9377/6080/5901, Dockge 5001, Uptime Kuma 3001. All other services use `expose`. Docker-published ports bypass `ufw`, so the Oracle security list is the effective filter; Phase 2 (`02-CONTEXT.md` D-04) reduces public exposure to Caddy on 80/443.

**CI Pipeline:**
- Forgejo Actions on Codeberg — `.forgejo/workflows/validate.yml`: `on: push` to `main` plus `workflow_dispatch`, concurrency group `validate-${{ github.ref }}` with cancel-in-progress, `runs-on: codeberg-small` (hosted runner), env `CI_FORCE_PINNED: "1"`, `CI_TOOLS_DIR: /tmp/dotfiles-ci-tools`, checkout action pinned by commit SHA from `data.forgejo.org` (v4.4.0).
  - Job `templates` (15 min): `bash ci/bootstrap-tools.sh` → `bash ci/render.sh gate` → `bash ci/check-regressions.sh` → `bash ci/test-release-helpers.sh` → `bash ci/self-test.sh`.
  - Job `compose` (5 min): `bash ci/bootstrap-tools.sh` → `bash ci/compose-config.sh`.
  - CI never decrypts: paths containing `encrypted_` are pruned, `include … | decrypt` is replaced by `"ci-placeholder-secret"`, and empty `.env` files stand in for the stack secrets.
  - If the hosted runner is unavailable, the fallback is a self-hosted `forgejo-runner` ("Plano B" in `docs/convencoes-e-testes.md`; not on the production VPS).
  - The same gate runs locally: `bash ci/bootstrap-tools.sh && bash ci/render.sh gate`.
- There is no GitHub Actions or GitLab CI config. `GITHUB_ACTIONS`, `GITLAB_CI`, `TRAVIS` and similar variables are only read by `home/.chezmoi.yaml.tmpl` to flag ephemeral environments.

**Deployment:**
- Manual. Each machine runs `chezmoi update` / `chezmoi apply`; VPS stacks start from Dockge or `docker compose up -d` in each stack dir. No pipeline deploys to the VPS.
- State flows back through git: `hermes-sync push` and `omniroute-sync push` export state and `chezmoi add --encrypt` it; committing and pushing is up to the user. The alias `hermes-sync-push` in `home/dot_zshrc.d/606-hermes.zsh.tmpl` is meant to chain `cd {{ .chezmoi.sourceDir }} && git add . && git commit … && git push` (staging every pending change under `home/`, not just the Hermes files), but the unescaped inner quotes around the commit message end the alias string early, so zsh defines it only up to `git commit -m backup:` and nothing is pushed.
- Termux helpers (`home/dot_zshrc.d/termux.zsh.tmpl`): `vps-update` (`ssh vps -- chezmoi apply`), `termux-sync` (`git pull` in the VPS source dir), `termux-backup` (rsync to `vps:~/backups/termux/`).

## Environment Configuration

**Required env vars:**
- None are required for a default apply. `home/.chezmoi.yaml.tmpl` reads the overrides `CHEZMOI_PROFILE`, `CHEZMOI_VPS`, `CHEZMOI_FORCE_GUI`, `CHEZMOI_FORCE_HEADLESS`, `CHEZMOI_SKIP_SHELL_PROBES` and the detection inputs `CI`, `GITHUB_ACTIONS`, `GITLAB_CI`, `TRAVIS`, `CIRCLECI`, `JENKINS_URL`, `BUILDKITE`, `DRONE`, `TF_BUILD`, `CI_SERVER`, `CODESPACES`, `GITPOD_WORKSPACE_ID`, `REPL_ID`, `REMOTE_CONTAINERS`, `DEVCONTAINER`, `DEVCONTAINERS`, `DISTROBOX`, `LIMA_INSTANCE`, `DOCKER_HOST`, `KUBERNETES_SERVICE_HOST`, `SSH_CONNECTION`, `SSH_CLIENT`, `SSH_TTY`, `DISPLAY`, `WAYLAND_DISPLAY`, `TERMUX_VERSION`.
- Exported into every zsh session: `OMNIROUTE_API_KEY` (`605-omniroute`); `CLAUDE_CODE_USE_OPENAI`, `OPENAI_BASE_URL`, `OPENAI_API_KEY`, `OPENAI_MODEL` (`604-openclaude`); the `OLLAMA_*` list (`311-ollama`); `EDITOR`, `GPG_TTY`, `DISPLAY=:0`, `XAUTHORITY` (`099-zshenv`); `COMPOSIO_INSTALL_DIR` (VPS only); the Zup bridge (`504-zup`); and whatever the four encrypted modules export.
- Optional for installers: `GITHUB_TOKEN` (raises the GitHub API rate limit in `github_latest_tag`).
- Per-stack `.env` names referenced by tracked files:
  - Hindsight: `HINDSIGHT_API_TENANT_API_KEY`, `HINDSIGHT_POSTGRES_PASSWORD`, `HINDSIGHT_LLM_API_KEY`, `HINDSIGHT_API_MCP_AUTH_TOKEN`.
  - Postgres: `POSTGRES_ADMIN_PASSWORD`, `HINDSIGHT_POSTGRES_PASSWORD`, `SYNAPSE_POSTGRES_PASSWORD`.
  - Qdrant: `QDRANT__SERVICE__API_KEY`. OmniRoute: `QDRANT_API_KEY` (and the commented `CDP_PROXY_TOKEN`).
  - Hermes (`~/.hermes/.env`): `OMNIROUTE_API_KEY`, `CAMOFOX_API_KEY` (used by the skill), `GMAIL_APP_PASSWORD` (used by Himalaya).
  - CamoFox and Ollama load their encrypted `.env` through `env_file: .env` without naming variables in tracked files. The Synapse stack also ships an encrypted `.env`, but `home/dot_local/opt/stacks/synapse/compose.yaml.tmpl` neither loads it nor interpolates from it.
  - Paired values that must stay in sync across stacks: `HINDSIGHT_POSTGRES_PASSWORD` (postgres ↔ hindsight); `SYNAPSE_POSTGRES_PASSWORD` (postgres) ↔ `encrypted_postgres-key.txt.asc` (synapse); `QDRANT_API_KEY` (omniroute) ↔ `QDRANT__SERVICE__API_KEY` (qdrant). Changing one side is a manual user step, because agents do not edit encrypted files.

**Secrets location:**
- 44 tracked `encrypted_*.asc` files, all GPG:
  - `home/dot_keys/` — 5 keys/IDs (table above).
  - `home/dot_zshrc.d/encrypted_{300-ai-api-keys,403-instivo,404-zup-keys,405-github-keys}.zsh.asc` — shell env modules.
  - `home/dot_local/opt/stacks/{camofox,hindsight,ollama,omniroute,postgres,qdrant,synapse}/encrypted_dot_env.asc` — 7 stack `.env` files.
  - Synapse: `home/dot_local/opt/stacks/synapse/encrypted_{postgres-key,registration-shared-secret-key,macaroon-secret-key,form-secret-key}.txt.asc` and 3 signing keys in `data/`.
  - OmniRoute restore: `restore/encrypted_private_config.sql.asc`, `restore/sync/encrypted_private_manifest.json.asc`, `restore/sync/encrypted_private_backup-note.txt.asc`.
  - OpenKnowledge: `home/dot_local/opt/stacks/openknowledge/secrets/encrypted_{private_codeberg_openknowledge,codeberg_openknowledge.pub,codeberg_known_hosts}.asc`.
  - Hermes: `home/dot_hermes/encrypted_private_dot_env.asc`, `encrypted_private_google_token.json.asc`, `encrypted_private_matrix-recovery-key.txt.asc`, `home/dot_hermes/home/documents/encrypted_curriculo_atualizado_ats.pdf.asc`.
  - Others: 6 SSH keys in `home/private_dot_ssh/`, `home/dot_aws/encrypted_private_credentials.asc`, `home/private_dot_config/glab-cli/encrypted_zup_token.txt.asc`, `home/private_dot_coderabbit/encrypted_private_auth.json.asc`, `home/private_dot_zup-worker/encrypted_token.txt.asc`, `home/dot_camofox/cookies/encrypted_linkedin.txt.asc`.
- Where decrypted secrets land: `~/.keys/`, `~/.ssh/`, `~/.aws/`, `~/.hermes/`, `~/.camofox/cookies/`, `~/.local/opt/stacks/<stack>/.env`, plus values inlined into rendered configs (`~/.claude/settings.json`, `~/.codex/auth.json`, `~/.config/opencode/opencode.json`, `~/.hindsight/coding-agent.json`, `~/.wakatime.cfg`, `~/.config/glab-cli/config.yml`, `~/.devin/mcp_config.json`, the Synapse `homeserver.yaml`, the zsh modules). `home/.chezmoiignore.tmpl` excludes `~/.local/**` only on the Omarchy host and on Itaú machines, so the VPS stack `.env` files and the rendered Synapse secrets also materialize on personal and Zup machines; `~/.hermes/` and `~/.keys/` are kept even on Itaú.
- Rules: agents never read, decrypt, edit or recreate `encrypted_*.asc` (`AGENTS.md`); a new secret is added by the user with `chezmoi add --encrypt` and referenced with `include … | decrypt`.

## Webhooks & Callbacks

**Incoming:**
- No webhook receiver is configured in tracked files. The inbound HTTP surface is the Caddy site table above (OmniRoute dashboard/API/WS, Hindsight `/v1` + `/mcp` + control plane, Hermes gateway API and dashboard, Synapse client/federation, Open WebUI, OpenKnowledge, Qdrant, Uptime Kuma) plus the ports CamoFox (9377/6080/5901) and Dockge (5001) publish directly.
- Matrix federation: Synapse serves `federation` on its 8008 listener behind Caddy; the Caddyfile has no `/.well-known/matrix/server` delegation.
- Hermes gateway platforms (Telegram, Discord, Slack, WhatsApp, Signal, Matrix) are not enabled in the plaintext config; any platform credentials are in the encrypted `.env`. The Hermes `webhook` platform appears only in commented examples.

**Outgoing:**
- LLM traffic: workstation clients and Hermes/Hindsight → OmniRoute → upstream providers configured in OmniRoute's state; direct calls from aichat, Claude Code Router, Qwen (OAuth) and Zup-bridge tools.
- Hindsight coding-agent client → `https://hindsight.fabiosouzadev.mywire.org/v1/...` (retain/recall/reflect, session retention, page refresh at `0 3 * * *`, codebase survey with `haiku`); Hermes → `http://hindsight:8888`.
- OmniRoute → LiteLLM pricing and models.dev metadata (every 12 h). Any OmniRoute webhooks or relay tokens are defined in its state DB (`webhooks`, `relay_tokens` tables, exported by `omniroute-sync` into the encrypted `restore/config.sql`), not in tracked plaintext.
- Hermes → Gmail IMAP/SMTP (Himalaya), Exa search, CamoFox, Nous Research telemetry.
- OpenKnowledge → Codeberg (git over SSH with the deploy key).
- Synapse → Matrix federation, `matrix.org` as trusted key server, URL-preview fetches.
- Apply time: installers and package repos, GitHub/GitLab release APIs, chezmoi externals (weekly refresh), zinit plugin downloads.
- Background: WakaTime heartbeats, Atuin sync, glab telemetry, CamoFox crash reports.

---

*Integration audit: 2026-12-04*
