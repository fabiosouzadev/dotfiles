---
last_mapped_commit: ab483ce027207e84d14b08cbf8c1d2e505e6e81c
last_mapped_at: 2026-12-10
---
# External Integrations

**Analysis Date:** 2026-12-10

> Scope: integrations configured by the chezmoi source state in `home/`. Secret values are never reproduced here. Each credential is referenced by file path and key/variable name, with one of these storage modes:
> - **encrypted**: a GPG `encrypted_*.asc` file in the repo.
> - **templated**: decrypted into a template at apply time with `include <file> | decrypt`.
> - **env**: read at runtime from an env file that is itself encrypted in the repo.
> - **plaintext**: committed as-is.

## APIs & External Services

**LLM gateway - OmniRoute (self-hosted, central):**
- OmniRoute is an OpenAI/Anthropic-compatible router with provider fallback. Every AI client in the repo talks to it rather than to providers directly.
  - Deployment: `home/dot_local/opt/stacks/omniroute/compose.yaml.tmpl`, image `ghcr.io/cheaper-inference/omniroute:3.8.55-web-bun`.
  - Ports: 20128 dashboard, 20129 API (`/v1`), 20132 live WebSocket.
  - Settings in that file: Redis quota store at lines 38-40; Qdrant memory at lines 42-50; `REQUIRE_API_KEY=true` and `ALLOW_API_KEY_REVEAL=true` at lines 35-36.
  - Public names through Caddy: `omniroute.fabiosouzadev.mywire.org` (dashboard), `omniroute-api.fabiosouzadev.mywire.org` (API), and plain `http://:20132` (WebSocket).
  - Upstream provider credentials, combos and OmniRoute API keys live in its SQLite DB (`~/.local/opt/stacks/omniroute/data/storage.sqlite`) and in the stack env:
    - encrypted `home/dot_local/opt/stacks/omniroute/encrypted_dot_env.asc`
    - encrypted DB export `home/dot_local/opt/stacks/omniroute/restore/encrypted_private_config.sql.asc`; the exported tables (`provider_connections`, `api_keys`, `combos`, `webhooks`, `cloud_agent_credentials`, ...) are listed in `home/dot_local/bin/executable_omniroute-sync:158-215`
  - Outbound feeds:
    - LiteLLM pricing (`PRICING_SYNC_SOURCES=litellm`, lines 52-54)
    - models.dev metadata (lines 56-58)
    - Arena ELO sync is disabled (lines 60-61)
    - embeddings use `mistral/mistral-embed` (line 47)
  - Alternative native runtime (no script enables it): `home/private_dot_config/private_systemd/private_user/omniroute.service.tmpl` runs `~/.local/src/OmniRoute/bin/omniroute.mjs serve` with `EnvironmentFile=~/.omniroute/.env`.

| Client | File | Endpoint | Credential |
|--------|------|----------|------------|
| Claude Code | `home/dot_claude/settings.json.tmpl:6-14` | `ANTHROPIC_BASE_URL` = VPS public IP over plain HTTP, port 20129; every model alias = `reasoning` | `ANTHROPIC_AUTH_TOKEN` (templated) |
| Codex | `home/dot_codex/private_config.toml.tmpl:2-16`, `home/dot_codex/auth.json.tmpl:6`, `home/dot_codex/omniroute.config.toml.tmpl` | same IP endpoint, `wire_api = "responses"`, model `omniroute/coding` | `env_key = "OMNIROUTE_API_KEY"`; `OPENAI_API_KEY` in `auth.json` (templated) |
| OpenCode | `home/private_dot_config/opencode/opencode.json.tmpl:13-31` | same IP endpoint via `@ai-sdk/openai-compatible`; models `omniroute/code`, `omniroute/reasoning` | `provider.omniroute.options.apiKey` (templated) |
| OpenClaude (shell env) | `home/dot_zshrc.d/604-openclaude.zsh.tmpl:110-118` | same IP endpoint; `OPENAI_MODEL=omniroute/work` | `OPENAI_API_KEY` (templated) |
| Any shell tool | `home/dot_zshrc.d/605-omniroute.zsh.tmpl:7` | - | `OMNIROUTE_API_KEY` (templated) |
| Hermes | `home/dot_hermes/config.yaml.tmpl:84,116-120,421,2538-2542` | `http://omniroute:20129/v1` on the Docker network, model `agentic` | `${OMNIROUTE_API_KEY}` (env, `~/.hermes/.env`) |
| Hindsight | `home/dot_local/opt/stacks/hindsight/compose.yaml.tmpl:47-62` | `http://omniroute:20129/v1`, model `for-hindsight` | `${HINDSIGHT_LLM_API_KEY}` (env) |
| Devin (Windows, MCP) | `home/AppData/Roaming/devin/mcp_config.json.tmpl:27-33` | `https://omniroute.fabiosouzadev.mywire.org/api/mcp/stream` | `Authorization: Bearer` (templated) |
| Open WebUI | `home/dot_local/opt/stacks/openwebui/compose.yaml.tmpl:10-12` | joins `omniroute-network`; connection settings live in the `openwebui_data` volume | not in repo |

- Every templated entry reads `home/dot_keys/encrypted_omniroute-key.txt.asc`, or `home/dot_keys/encrypted_omniroute-key-zup.txt.asc` when `.settings.workplace == "Zup"`. Reuse this exact block for new clients:
  ```gotemplate
  {{- $omniroute_key := joinPath .chezmoi.sourceDir "dot_keys" "encrypted_omniroute-key.txt.asc" -}}
  {{- if eq .settings.workplace "Zup" -}}
  {{-   $omniroute_key = joinPath .chezmoi.sourceDir "dot_keys" "encrypted_omniroute-key-zup.txt.asc" -}}
  {{- end -}}
  "apiKey": "{{ include $omniroute_key | decrypt | trim }}"
  ```
- Point new clients at the TLS hostname `https://omniroute-api.fabiosouzadev.mywire.org/v1`. The current Claude Code, Codex, OpenCode and OpenClaude configs send the bearer token in cleartext to the raw IP on port 20129.

**Other LLM / AI providers (direct, not through OmniRoute):**
- OpenRouter, Google Gemini and local Ollama:
  - `home/dot_claude-code-router/config.json`: `OPENROUTER_API_KEY` and `GEMINI_API_KEY` are interpolated from the environment at runtime. Ollama is at `http://localhost:11434` with the placeholder key `ollama`.
  - `home/private_dot_config/aichat/config.yaml.tmpl`: Ollama, Gemini and OpenRouter clients. The `api_key` lines are commented, so the keys come from the environment.
- Zup provider fan-out: `home/dot_zshrc.d/504-zup.zsh.tmpl` renders only when `workplace == "Zup"`. It maps `ZUP_*` variables to standard names:
  - `OLLAMA_API_KEY`
  - `GITHUB_PERSONAL_ACCESS_TOKEN`, `GH_TOKEN`, `GITHUB_TOKEN`, `GITHUB_COPILOT_TOKEN`
  - `GEMINI_API_KEY`, `CURSOR_API_KEY`, `OPENCODE_API_KEY`, `OPENROUTER_OPENAI_BASE_URL`/`OPENROUTER_API_KEY`, `SWEEP_TOKEN`, `DEEPSEEK_API_KEY`
  - `CLOUDFLARE_ACCOUNT_ID`/`CLOUDFLARE_API_TOKEN`/`CLOUDFLARE_API_KEY`/`CLOUDFLARE_GATEWAY_ID`/`CF_AIG_TOKEN` (Workers AI and AI Gateway)
  - `ZAI_*` (Zhipu; base URLs on `open.bigmodel.cn`, lines 42-45)
  - `CEREBRAS_*`, `MISTRAL_API_KEY`, `FIREWORKS_API_KEY`, `KILOCODE_API_KEY`, `GITLAB_TOKEN`/`GITLAB_HOST`
  - The values come from encrypted `home/dot_zshrc.d/encrypted_404-zup-keys.zsh.asc`, which is sourced first because `404` sorts before `504`.
- Personal AI keys: encrypted `home/dot_zshrc.d/encrypted_300-ai-api-keys.zsh.asc`; the variable names cannot be inspected.
- Qwen Code logs in with `qwen-oauth` (`home/dot_qwen/settings.json.tmpl:2-6`).
- Hermes auxiliary services (`home/dot_hermes/config.yaml.tmpl`):
  - Exa web search (`web.backend: exa`, `provider_tier.exa: free`, lines 2543-2546)
  - CUA computer use (2547-2548)
  - image generation via `openai-codex` / `gpt-image-2-medium` (2549-2551)
  - speech-to-text with local Whisper `base` plus OpenAI `whisper-1` (1830-1883)
  - Codex device-code login and `adopt_external_logins: true` (2351-2362)
- Local Ollama on desktops: env from `home/.chezmoidata/ollama.yaml`, exported by `home/dot_zshrc.d/311-ollama.zsh.tmpl:3-5` (`OLLAMA_HOST=127.0.0.1:11434`). Installation is off (`features.ollama.install: false`, `home/.chezmoi.yaml.tmpl:190-193`). The VPS runs the `ollama/ollama:latest` stack on `edge-network`, not proxied by Caddy.

**Agent memory & knowledge:**
- Hindsight - self-hosted memory service, `ghcr.io/vectorize-io/hindsight:1.2.3`.
  - API and MCP listen on 8888; the UI is on 9999.
  - Caddy routes `hindsight.fabiosouzadev.mywire.org` (plus aliases): `/v1/*` and `/mcp/*` go to 8888, everything else to 9999.
  - MCP tools are limited to `retain,recall,reflect` (`home/dot_local/opt/stacks/hindsight/compose.yaml.tmpl:88-89`).
  - Server auth: `HINDSIGHT_API_TENANT_API_KEY` and `HINDSIGHT_API_MCP_AUTH_TOKEN` (env, `home/dot_local/opt/stacks/hindsight/encrypted_dot_env.asc`).
  - Clients:
    - Coding agents: `home/dot_hindsight/coding-agent.json.tmpl` (public `apiUrl`; `apiToken` templated from `home/dot_keys/encrypted_hindsight-key.txt.asc`; `bankIdTemplate: coding-agent::{gitProject}`).
    - Claude Code and Qwen hooks plus Codex/Qwen MCP under `~/.hindsight/coding-agents/dist/`, referenced through hard-coded `/home/fabio.souza/` paths.
    - OpenCode plugin (`home/private_dot_config/opencode/opencode.json.tmpl:11`).
    - Hermes memory provider (`home/dot_hermes/config.yaml.tmpl:1047`), configured by `home/dot_hermes/hindsight/private_config.json.tmpl` (`http://hindsight:8888`, bank `hermes-bank`).
    - Hermes MCP banks `personal-bank` and `coding-agent::chezmoi` (`config.yaml.tmpl:1744-1753`), using `${HINDSIGHT_API_URL}` and `${HINDSIGHT_API_MCP_AUTH_TOKEN}` (env).
    - Devin MCP `personal` (`home/AppData/Roaming/devin/mcp_config.json.tmpl:19-26`), Bearer templated from the same key file.
  - Client installer: `@vectorize-io/hindsight-coding-agents install all` (`home/.chezmoidata/ai_tools.yaml:45-47`).
- OpenKnowledge (`@inkeep/open-knowledge`):
  - VPS stack `home/dot_local/opt/stacks/openknowledge/`: local image built from its `Dockerfile`, `OK_EXTERNAL_URL` = `https://ok.fabiosouzadev.mywire.org`.
  - Content is the Git repo `git@codeberg.org:fabiosouzadev/my-knowledge.git`, cloned and authenticated at boot by `entrypoint.sh:44-95`. The Codeberg deploy key and known_hosts come in as Docker secrets (`compose.yaml.tmpl:25-42`); their files are encrypted under `secrets/`.
  - Hermes reaches the MCP endpoint `https://ok.fabiosouzadev.mywire.org/mcp` through `npx -y mcp-remote` (`config.yaml.tmpl:1754-1759`).
  - On Windows, Devin runs a local stdio MCP (`mcp_config.json.tmpl:6-18`) with `NODE_TLS_REJECT_UNAUTHORIZED=0`. The local CLI comes from mise (`npm:@inkeep/open-knowledge`).
- agentmemory: `npm install -g @agentmemory/agentmemory` on the VPS (`home/.chezmoiscripts/vps/run_once_after_531-install-agentmemory.sh.tmpl:24`). Its `agentmemory.service` user unit is not in the repo.

**Agent tools, SaaS and automation:**
- Composio:
  - Hermes MCP at `https://connect.composio.dev/mcp` with header `x-consumer-api-key: ${COMPOSIO_API_KEY}` (env; `home/dot_hermes/config.yaml.tmpl:1738-1743`).
  - Claude Code plugin `composio@composio` (`home/dot_claude/settings.json.tmpl:267-269`).
  - CLI installed from `https://composio.dev/install` on non-VPS hosts only (`home/.chezmoidata/ai_tools.yaml:80-83`; gate at `home/.chezmoiscripts/unix/run_once_after_590-install-ai-tools.sh.tmpl:41`). The `PATH` export exists only on the VPS (`home/dot_zshrc.d/312-source-composio.zsh.tmpl`).
- Notion: Hermes MCP at `https://mcp.notion.com/mcp` with `auth: oauth` (`config.yaml.tmpl:1735-1737`). Hermes stores the token at runtime; it is not in the repo.
- Camofox - anti-detect Firefox automation.
  - Stack `home/dot_local/opt/stacks/camofox/compose.yaml.tmpl`, image `ghcr.io/jo-inc/camofox-browser:1.19.0`. REST (9377), noVNC (6080) and VNC (5901) are published directly on the host.
  - Hermes plugin `camofox` (`config.yaml.tmpl:74-76`) with `CAMOFOX_URL=http://camofox:9377` (`home/dot_local/opt/stacks/hermes/compose.yaml.tmpl:21`).
  - REST auth: `Authorization: Bearer $CAMOFOX_API_KEY` (env; see the skill file below, line 9).
  - A second, native npm install exists in `home/.chezmoiscripts/vps/run_once_after_532-install-camofox.sh.tmpl`.
- LinkedIn, through Camofox:
  - Skill: `home/dot_hermes/skills/devops/linkedin-camofox-cookie-import/SKILL.md.tmpl`.
  - Cookie jar: encrypted `home/dot_camofox/cookies/encrypted_linkedin.txt.asc`, deployed to `~/.camofox/cookies/linkedin.txt` and mounted read-only into Hermes and Camofox.
  - `LINKEDIN_EMAIL` and `LINKEDIN_PASSWORD` are env vars in `/opt/data/.env`, which is `~/.hermes/.env`.
  - **Plaintext secret:** line 60 of the skill embeds a LinkedIn `li_at` session cookie value inside the Netscape-format example.
- Gmail via Himalaya (inside the Hermes container): `home/dot_hermes/home/dot_config/himalaya/config.toml.tmpl` uses IMAP `imap.gmail.com:993` and SMTP `smtp.gmail.com:465`. Its password command reads `GMAIL_APP_PASSWORD` from `/opt/data/.env` (env).
- Google account token for Hermes: encrypted `home/dot_hermes/encrypted_private_google_token.json.asc`; scopes cannot be inspected.
- Messaging platforms for Hermes:
  - Credentials are env vars in `~/.hermes/.env` (encrypted `home/dot_hermes/encrypted_private_dot_env.asc`).
  - The platform blocks in `config.yaml.tmpl` are commented examples; `platform_toolsets` maps telegram/discord/whatsapp/slack/signal (lines 1541-1547).
  - Matrix is self-hosted (Synapse, under Data Storage and Auth). The bot's recovery key is encrypted at `home/dot_hermes/encrypted_private_matrix-recovery-key.txt.asc`.
- Telemetry sent upstream:
  - Hermes `telemetry.shared_metrics.enabled/send: true` (`config.yaml.tmpl:2340-2350`)
  - Camofox `CAMOFOX_CRASH_REPORT_ENABLED=true`
  - glab `telemetry: true` (`home/private_dot_config/glab-cli/private_config.yml.tmpl:22`)

**Developer services:**
- WakaTime:
  - Config: `home/private_dot_wakatime.cfg.tmpl:2-3`, `api_key` templated from `home/dot_keys/encrypted_wakatime-key.txt.asc`.
  - Clients: wakatime-cli (`home/.chezmoiscripts/unix/run_once_after_534-install-wakatime-cli.sh.tmpl`), `sobolevn/wakatime-zsh-plugin` (`home/dot_zshrc.d/101-zinit-plugins.zsh.tmpl:38-39`), `wakatime/tmux-wakatime` (`home/private_dot_config/tmux/tmux.conf.tmpl:242`), `opencode-wakatime` (`opencode.json.tmpl:10`).
- Atuin history sync (`home/private_dot_config/private_atuin/private_config.toml.tmpl`):
  - `auto_sync = true` (line 32) against the default server; `sync_address` is commented at line 38, so this is Atuin cloud.
  - `[sync] records = true` (256) and `[dotfiles] enabled = true` (375).
  - The session token and encryption key live in `~/.local/share/atuin/`, outside the repo.
- CodeRabbit CLI: encrypted `home/private_dot_coderabbit/encrypted_private_auth.json.asc`, deployed to `~/.coderabbit/auth.json`.
- Bitwarden: `home/private_dot_config/rbw/config.json` configures the rbw client against the default Bitwarden cloud (`base_url: null`). No chezmoi template calls a password manager.
- Zup internal worker token: encrypted `home/private_dot_zup-worker/encrypted_token.txt.asc`, deployed to `~/.zup-worker/token.txt`.

**Source control & forges:**
- Codeberg:
  - `origin` is `https://codeberg.org/fabiosouzadev/dotfiles.git` (`git remote -v`).
  - OpenKnowledge deploy key (see above).
  - Itau credential helper `[credential "https://codeberg.org"] provider = generic` (`home/private_dot_config/git/config.itau.inc.tmpl:12-13`).
  - Host keys in `home/private_dot_ssh/private_known_hosts.tmpl:18-20`.
- GitHub:
  - `fabiosouzadev/dotfiles` is the bootstrap source of `chezmoi init --apply fabiosouzadev`, because chezmoi resolves a bare username to GitHub (`README.md:20,27,34`). It is also referenced at `home/private_dot_config/tmux/tmux.conf.tmpl:3`.
  - No mirror configuration is stored in the repo. Keep GitHub in sync with Codeberg on the server side, or the README bootstrap installs a stale tree.
  - Personal repos are cloned over SSH (`home/.chezmoidata/repos.json:10-26`) by `home/.chezmoiscripts/unix/run_onchange_after_605-clone-my-repos.sh.tmpl`.
  - Externals come from GitHub (`home/.chezmoiexternals/*.toml.tmpl`).
  - Release lookups use the GitHub REST API (`home/.chezmoitemplates/common/script_release_helpers:144-151`, optional `GITHUB_TOKEN`).
  - Tokens are in encrypted `home/dot_zshrc.d/encrypted_405-github-keys.zsh.asc`.
- GitLab.com: glab's default host (`home/private_dot_config/glab-cli/private_config.yml.tmpl:16`) and the glab release API (`gitlab_latest_tag 34675721` in `home/.chezmoiscripts/unix/run_once_after_528-install-glab.sh.tmpl:40`).
- Claro self-hosted GitLab `gitdev.clarobrasil.mobi` (Zup work):
  - glab host block with `token` templated from `home/private_dot_config/glab-cli/encrypted_zup_token.txt.asc` (lines 77-85).
  - Work repos in `home/.chezmoidata/repos.json:27-51`.
  - `GITLAB_HOST` is set by `home/.chezmoiscripts/windows/run_once_after_528-install-glab.ps1.tmpl:89-91` and `home/dot_zshrc.d/504-zup.zsh.tmpl:61-62`.
- Git identity and signing:
  - Per-profile includes come from `home/private_dot_config/git/config.tmpl:48-66`: `config.zup.inc`, `config.itau.inc`, `config.vps.inc`, and `config.personal.inc` + `config.personal-ssh.inc`.
  - `commit.gpgsign` and `tag.gpgSign` are `true`.
  - `home/private_dot_config/git/config.agents.inc.tmpl` exists but nothing includes it.

**Corporate cloud & registries (work profiles):**
- AWS (Claro): SSO profile in `home/dot_aws/private_config.tmpl` (role `ViewOnlyAccess`, region `us-east-1`). Credentials are encrypted at `home/dot_aws/encrypted_private_credentials.asc`.
- AWS CodeArtifact Maven mirror: `home/dot_m2/settings.xml.tmpl:17-43` (`mirrorOf *`).
  - **Plaintext secret:** the `<servers><server><password>` of server id `claro-codeartifact-claro-flex-artifacts` (line 12) is a committed CodeArtifact authorization token, neither templated nor encrypted.
  - Fix: move it into an encrypted file read with `include | decrypt`, or generate it at runtime with `aws codeartifact get-authorization-token`.
- Itaú internal (Windows/Devin), in `home/AppData/Roaming/devin/mcp_config.json.tmpl`:
  - `iuclick` MCP (lines 34-51): `npx -y @ai-stack-fn7/mcp-servers@0.1.26` from an internal Artifactory npm registry, with `NODE_TLS_REJECT_UNAUTHORIZED=0` and `npm_config_strict_ssl=false`. `IUCLICK_TOKEN` and `IUCLICK_COOKIES` are set to empty strings.
  - `bulk-metadata-edit` MCP over HTTP (lines 52-57): an internal agent gateway, with `oauthClientId` templated from `home/dot_keys/encrypted_bulk-metadata-edit-key.txt.asc`.
  - Git on the Itau profile turns off TLS verification (`http.sslVerify = false`, `config.itau.inc.tmpl:10-11`) and enables Git LFS (lines 1-5).

**Networking & DNS:**
- Tailscale:
  - `home/.chezmoiscripts/unix/run_once_after_556-configure-tailscale.sh.tmpl` installs it on Linux (`curl -fsSL https://tailscale.com/install.sh | sh`, `systemctl enable --now tailscaled`). The `sudo tailscale up` login stays manual, and the script is skipped on Zup.
  - Flag `features.tailscale.enabled` comes from `home/.chezmoidata/vps/features.yaml:4-5`.
  - Termux uses `home/.chezmoiscripts/termux/run_once_after_101-termux-tailscale.sh.tmpl`; macOS gets it from MacPorts.
- Dynamic-DNS hostnames (no updater in the repo):
  - Primary `*.fabiosouzadev.mywire.org`, with aliases `*.fabiosouzadev.ooguy.com`, `*-fabiosouzadev.duckdns.org`, `hindsight-fabiosouzadev.publicvm.com` and `hindsight.fabiosouzadev.remotewire.net` (`home/dot_local/opt/stacks/caddy/Caddyfile.tmpl`).
  - SSH targets: `fabiosouzadev.duckdns.org` (`home/.chezmoidata/termux/data.yaml:28`) and `fabiosouzadev.mytunnel.org` (known_hosts).
  - The VPS public IP is hard-coded in the AI client configs above, in `home/dot_local/opt/stacks/omniroute/compose.yaml.tmpl:27` and in known_hosts.

**Bootstrap download sources (unauthenticated, at apply time):**
- Pipe-to-shell installers:
  - `get.chezmoi.io` (README), `mise.run`, `tailscale.com/install.sh`, `ollama.com/install.sh`, `install.determinate.systems/nix`, `cursor.com/install`
  - `claude.ai/install.sh`, `aider.chat/install.sh`, `cli.kiro.dev/install`, `bob.ibm.com/download/bobshell.sh`, the kimchi and beads `install.sh` scripts on GitHub
  - `herdr.dev/install.sh`, `composio.dev/install`, `antigravity.google/cli/install.sh`, `pi.dev/install.sh`, `get.scoop.sh`, Homebrew `install.sh`
  - They run unpinned and unverified (`curl -fsSL {{ .url }} | {{ .shell }}` at `home/.chezmoiscripts/unix/run_once_after_590-install-ai-tools.sh.tmpl:47`).
- Registries:
  - Language and distro repos: npm, PyPI/git via `uv`, AUR (`aur.archlinux.org/paru.git`), the Arch repos.
  - apt PPAs: `xtradeb/apps`, `mkasberg/ghostty-ubuntu`, `damentz/liquorix`, `avengemedia/danklinux`, `avengemedia/dms`.
  - Vendor apt repos with signed keyrings: Antigravity, Brave, Mozilla, Google Chrome, Signal, VS Code, VSCodium, Tailscale, Noctalia, and Caddy on Cloudsmith.
  - Others: Homebrew taps, MacPorts distfiles, winget/msstore, Scoop buckets, Termux `pkg`, nixpkgs + `devenv.cachix.org`, `ghcr.io` and Docker Hub.
- Release assets:
  - GitHub Releases: jq, lazygit, atuin, wakatime-cli, delta, Nerd Fonts, Neovim nightly, tree-sitter, tmux, Ollama, IntelliJ IDEA, and the Ubuntu `.deb`s.
  - GitLab Releases: glab.
  - Only the jq fallback verifies a checksum.

## Data Storage

**Databases:**
- PostgreSQL 18 + pgvector (`pgvector/pgvector:pg18`): `home/dot_local/opt/stacks/postgres/compose.yaml.tmpl`, on bridge `postgres-network`, healthcheck `pg_isready`.
  - `home/dot_local/opt/stacks/postgres/init-databases.sh` creates three databases on first start:
    - `admin` (superuser `admin`)
    - `hindsight` (with `CREATE EXTENSION vector`)
    - `synapse` (`TEMPLATE template0`, collation `C`)
  - Credentials: `POSTGRES_ADMIN_PASSWORD`, `HINDSIGHT_POSTGRES_PASSWORD`, `SYNAPSE_POSTGRES_PASSWORD` (env, `home/dot_local/opt/stacks/postgres/encrypted_dot_env.asc`).
  - Connections:
    - Hindsight builds `HINDSIGHT_API_DATABASE_URL` from `${HINDSIGHT_POSTGRES_PASSWORD}` (env, `home/dot_local/opt/stacks/hindsight/encrypted_dot_env.asc`; `compose.yaml.tmpl:33-38`).
    - Synapse sets `database.args` in `home/dot_local/opt/stacks/synapse/data/homeserver.yaml.tmpl:37-46`, with `password` templated from `home/dot_local/opt/stacks/synapse/encrypted_postgres-key.txt.asc`.
    - The Synapse DB password therefore lives in two encrypted sources (the Postgres `.env` and the Synapse key file). Rotate both together.
- Qdrant v1.20 (vector store): `home/dot_local/opt/stacks/qdrant/compose.yaml.tmpl`.
  - Auth: `QDRANT__SERVICE__API_KEY` (env, `home/dot_local/opt/stacks/qdrant/encrypted_dot_env.asc`).
  - Consumer: OmniRoute (`QDRANT_HOST=qdrant`, collection `omniroute-memory`, vector size 1024, `QDRANT_API_KEY` env).
  - Exposed publicly through Caddy (`qdrant.fabiosouzadev.mywire.org` and host port 6333).
- SQLite (embedded):
  - OmniRoute `storage.sqlite` (bind mount `~/.local/opt/stacks/omniroute/data`)
  - Hermes `state.db` and `kanban.db` under `~/.hermes` (`database.journal_mode: wal`, `home/dot_hermes/config.yaml.tmpl:20-21`)
  - Atuin history, and the internal DBs of Open WebUI and Uptime Kuma

**File Storage:**
- Local filesystem and Docker volumes only.
  - Named volumes: `caddy_data`, `caddy_config`, `ollama_data`, `openwebui_data`, `openknowledge-data`, `postgres_data`, `qdrant_data`, `redis-data`.
  - Bind mounts: `~/.hermes` → `/opt/data`; `~/.camofox/{profiles,cookies,traces}`; `synapse/data` (media store `/data/media_store`, 50M upload limit); `/home/ubuntu/.local/share/apps/uptime-kuma` (hard-coded); `~/.local/share/apps/dockge`.
- Backups go into this git repo, encrypted, via `chezmoi add --encrypt`:
  - `home/dot_local/bin/executable_hermes-sync` backs up the Hermes `.env`, `auth.json`, `gmail_app_password.txt` and memories (lines 34-40).
  - `home/dot_local/bin/executable_omniroute-sync` backs up `.env`, `restore/config.sql` and the manifest (lines 131-136).
  - The alias `hermes-sync-push` runs `git add . && git commit && git push` automatically (`home/dot_zshrc.d/606-hermes.zsh.tmpl:27`).
- Termux backups go to the VPS over `rsync` (`home/dot_zshrc.d/termux.zsh.tmpl:106-118`). There is no object storage.

**Caching:**
- Redis 8.6.5 (`redis:8.6.5-alpine`), `home/dot_local/opt/stacks/redis/compose.yaml.tmpl`:
  - AOF + RDB persistence, `--maxmemory 512mb`, `allkeys-lru`.
  - `--protected-mode no` with no password; reachable only on bridge `redis-network`.
  - Consumer: OmniRoute (`REDIS_URL`, `QUOTA_STORE_DRIVER=redis`).
  - Keep Redis off `edge-network`.

## Authentication & Identity

**Auth Provider:**
- Custom per-service credentials. There is no shared IdP/SSO in front of the self-hosted services, and Caddy adds no authentication layer.
  - OmniRoute: API keys are enforced (`REQUIRE_API_KEY=true`) and stored in its DB; `ALLOW_API_KEY_REVEAL=true`.
  - Hindsight: tenant API key for REST plus an MCP bearer token.
  - Qdrant: service API key.
  - Camofox: bearer API key.
  - Redis: no auth.
  - Synapse:
    - `enable_registration: false`.
    - `registration_shared_secret`, `macaroon_secret_key` and `form_secret` are templated from `home/dot_local/opt/stacks/synapse/encrypted_{registration-shared-secret,macaroon-secret,form-secret}-key.txt.asc` (`homeserver.yaml.tmpl:15-18,59-63`).
    - Server signing keys are encrypted at `home/dot_local/opt/stacks/synapse/data/encrypted_*.signing.key.asc` (one per server name).
    - `trusted_key_servers: matrix.org`.
  - Hermes gateway (8642) and dashboard (9119): `home/dot_hermes/config.yaml.tmpl` has no auth block; its `dashboard` key only sets `theme: mono` (lines 2582-2583). Any auth must come from `~/.hermes/.env`.
  - Uptime Kuma, Dockge, Open WebUI and OpenKnowledge use their own logins, stored in their volumes.
  - OAuth flows that clients handle at runtime: Notion MCP (Hermes), `qwen-oauth`, Codex device code (Hermes), the Google token (encrypted file), AWS SSO (`~/.aws/config`), and the Itaú `bulk-metadata-edit` client id (templated).
- Pattern for file-based secrets in templates (from `homeserver.yaml.tmpl:15,41`):
  ```gotemplate
  {{ $postgresKey := joinPath .chezmoi.sourceDir "dot_local" "opt" "stacks" "synapse" "encrypted_postgres-key.txt.asc" -}}
  password: {{ include $postgresKey | decrypt | trim }}
  ```

**SSH & signing identities:**
- SSH private keys (encrypted):
  - `home/private_dot_ssh/encrypted_private_id_ed25519_{personal,vps,zup,itau}.asc`
  - `home/private_dot_ssh/encrypted_private_readonly_ssh-key-oracle-dev-2.key.asc`, used from Termux to reach the VPS (`home/.chezmoiscripts/termux/run_once_after_100-termux-ssh-setup.sh.tmpl:11`)
  - Public keys are committed in plaintext (`home/private_dot_ssh/*.pub`).
  - Git picks the key through `core.sshCommand` in `config.{personal-ssh,vps,zup}.inc.tmpl`.
- GPG: the chezmoi recipient (`home/.chezmoi.yaml.tmpl:292-296`) and a per-profile git `signingkey` (public key IDs) in `home/private_dot_config/git/config.*.inc.tmpl`.

## Monitoring & Observability

**Error Tracking:**
- None; there is no Sentry or similar.
- Only upstream telemetry exists: Hermes shared metrics, Camofox crash reports and glab telemetry. Synapse has `report_stats: false`.

**Uptime & health:**
- Uptime Kuma 2 (`louislam/uptime-kuma:2`, mounts `/var/run/docker.sock`) at `uptime.fabiosouzadev.mywire.org` / host port 3001. Monitors are configured in its UI, not in the repo.
- Compose healthchecks:
  - OmniRoute: `node healthcheck.mjs`
  - Camofox: `curl -f http://localhost:9377/health`
  - Postgres: `pg_isready`
  - Redis: `redis-cli ping`
  - Synapse: `curl -fSs http://localhost:8008/health`
  - Hindsight's healthcheck is commented out (`home/dot_local/opt/stacks/hindsight/compose.yaml.tmpl:191-198`).
- The Termux helper `vps-status` probes OmniRoute at `http://localhost:20128/health` over SSH (`home/dot_zshrc.d/termux.zsh.tmpl:135-138`).

**Logs:**
- Containers log to stdout/stderr (`docker logs`). Caddy writes JSON access logs to stdout through the `(common)` snippet (`home/dot_local/opt/stacks/caddy/Caddyfile.tmpl:1-15`).
- Log levels:
  - OmniRoute `APP_LOG_LEVEL=debug`
  - Hindsight `HINDSIGHT_API_LOG_LEVEL: debug` plus `HINDSIGHT_API_AUDIT_LOG_ENABLED`
  - Qdrant `DEBUG`, Redis `warning`
  - Synapse uses `home/dot_local/opt/stacks/synapse/data/*.log.config.tmpl`; the homeserver points at the `matrix.fabiosouzadev.mywire.org` variant (line 49).
- Other log locations:
  - The systemd user units (`omniroute.service`, `hermes-dashboard.service`) log to journald.
  - The Hermes gateway writes `~/.hermes/logs/gateway.log` (alias `hermes-logs`).
  - Ollama in user mode writes `~/.ollama/logs/server.log`.
  - On interactive runs, chezmoi prints the detected profile and flags to stdout (`home/.chezmoi.yaml.tmpl:229-247`).

## CI/CD & Deployment

**Hosting:**
- Oracle Cloud VPS (Ubuntu, user `ubuntu`, profile `vps`). Stacks render to `~/.local/opt/stacks/<name>/` and are started either with `docker compose up -d` or with Dockge:
  - Dockge is defined in `home/dot_local/opt/dockge/compose.yaml.tmpl`: port 5001, `DOCKGE_STACKS_DIR`, `/var/run/docker.sock`, console enabled.
- Ingress through the Caddy stack (`caddy:alpine`):
  - Host ports 80/443 (+443/udp) with automatic TLS per hostname.
  - Plain-HTTP `http://:<port>` site blocks are also published on host ports 3001, 6333, 8008, 8084, 8085, 8642, 9119, 9999, 20128, 20129 and 20132 (`home/dot_local/opt/stacks/caddy/compose.yaml.tmpl:37-51`).
- Host-port conflicts to resolve before deploying:
  - Uptime Kuma also publishes host port 3001 (`home/dot_local/opt/stacks/uptime-kuma/compose.yaml.tmpl:9-10`), so only one of Caddy and Uptime Kuma can bind it. Drop the Uptime Kuma `ports:` entry and reach it through Caddy.
  - Camofox publishes 9377/6080/5901 directly.
  - `home/.chezmoiscripts/vps/run_once_after_530-install-caddy.sh.tmpl` also installs a native Caddy from the Cloudsmith apt repo, which competes with the Caddy container for 80/443. Run only one.
  - The user unit `home/private_dot_config/private_systemd/private_user/hermes-dashboard.service.tmpl` (`--port 9119 --host 0.0.0.0`) would collide with Caddy's host port 9119. It is deployed to every Linux machine but no script enables it.
- Hostname → upstream map (`home/dot_local/opt/stacks/caddy/Caddyfile.tmpl`):

| Hostname | Upstream |
|----------|----------|
| `uptime.*` | `uptime-kuma:3001` |
| `qdrant.*` | `qdrant:6333` |
| `matrix.*` (`/_matrix/*`, `/_synapse/client/*`) | `synapse:8008` |
| `chat.*` | `openwebui:8080` |
| `ok.*` | `openknowledge:8080` |
| `hermes-api.*` | `hermes:8642` (300s read/write timeouts) |
| `hermes.*` | `hermes:9119` |
| `hindsight.*` | `hindsight:8888` (`/v1/*`, `/mcp/*`) and `hindsight:9999` (rest) |
| `omniroute.*` | `omniroute:20128` |
| `omniroute-api.*` | `omniroute:20129` |
| `:20132` | `omniroute:20132` |

- Docker networks:
  - External `edge-network` must be created by hand.
  - Stack-owned networks: `postgres-network`, `redis-network`, `qdrant-network`, `hindsight-network`, `camofox-network`, `openknowledge-network`, `omniroute-network`, `synapse-network`. Consumers join them as `external`, so bring the owning stacks up first.
- Deployment flow:
  - On the VPS, `chezmoi update` (git pull + apply) re-renders the compose files and decrypts the `.env` files; then restart the affected stack.
  - From Termux: `vps-update` (`ssh vps -- chezmoi apply`) and `termux-sync` (`home/dot_zshrc.d/termux.zsh.tmpl:30-33,141-145`).
- Stack files are not VPS-only. `home/.chezmoiignore.tmpl` ignores `.local/**` only for Itau and `*omarchy*` hosts, so every other machine renders `~/.local/opt/stacks/**` and decrypts their `.env` files. Only `.chezmoiscripts/vps/**`, `hermes-sync` and `omniroute-sync` are VPS-gated (lines 82-86).

**CI Pipeline:**
- None in the tree.
  - `README.md:218-221`, `docs/convencoes-e-testes.md:168-263` and `docs/estrutura.md:16-17` describe a Forgejo Actions workflow (`.forgejo/workflows/validate.yml`) and `ci/*.sh` scripts, but those paths do not exist.
  - They can be recovered from git history, for example `git show ab483ce^:.forgejo/workflows/validate.yml` and `git show ab483ce^:ci/render.sh`.
- CI awareness in templates:
  - `home/.chezmoi.yaml.tmpl:17-28` detects `CI`, `GITHUB_ACTIONS`, `GITLAB_CI`, `TRAVIS`, `CIRCLECI`, `JENKINS_URL`, `BUILDKITE`, `DRONE`, `TF_BUILD` and `CI_SERVER`, and sets `settings.ephemeral`.
  - `home/.chezmoitemplates/common/script_is_not_ephemeral` then makes scripts `exit 0`.

## Environment Configuration

**Required env vars:**
- chezmoi detection overrides (optional): `CHEZMOI_PROFILE`, `CHEZMOI_VPS`, `CHEZMOI_FORCE_GUI`, `CHEZMOI_FORCE_HEADLESS`, `CHEZMOI_SKIP_SHELL_PROBES`.
- Install scripts (optional): `GITHUB_TOKEN`, which raises the GitHub API rate limit. `script_release_helpers:149-151` sends it only as a header. The IntelliJ scripts send `Authorization: Bearer ${GITHUB_TOKEN:-}` even when it is empty.
- Hermes (`~/.hermes/.env`, encrypted source `home/dot_hermes/encrypted_private_dot_env.asc`): `OMNIROUTE_API_KEY`, `COMPOSIO_API_KEY`, `HINDSIGHT_API_URL`, `HINDSIGHT_API_MCP_AUTH_TOKEN`, `CAMOFOX_API_KEY`, `GMAIL_APP_PASSWORD`, `LINKEDIN_EMAIL`, `LINKEDIN_PASSWORD`, plus the messaging-platform credentials.
- Hindsight stack `.env`: `HINDSIGHT_API_TENANT_API_KEY`, `HINDSIGHT_POSTGRES_PASSWORD`, `HINDSIGHT_LLM_API_KEY`, `HINDSIGHT_API_MCP_AUTH_TOKEN`.
- Postgres stack `.env`: `POSTGRES_ADMIN_PASSWORD`, `HINDSIGHT_POSTGRES_PASSWORD`, `SYNAPSE_POSTGRES_PASSWORD`.
- Qdrant stack: `QDRANT__SERVICE__API_KEY`.
- OmniRoute stack: `QDRANT_API_KEY`, plus the rest of its own `.env`.
- Camofox, Ollama and Synapse stacks use `env_file: .env`; the variable names cannot be inspected.
- Shell (rendered into `~/.zshrc.d`):
  - `OMNIROUTE_API_KEY` (605)
  - `CLAUDE_CODE_USE_OPENAI`, `OPENAI_BASE_URL`, `OPENAI_API_KEY`, `OPENAI_MODEL` (604)
  - the `ZUP_*` → provider mapping (504)
  - Ollama tuning `OLLAMA_*` (311)
  - claude-code-router's `OPENROUTER_API_KEY` and `GEMINI_API_KEY`
- Native OmniRoute unit: `~/.omniroute/.env`, which the repo does not provide.

**Secrets location:**
- Mechanism: chezmoi GPG encryption only (`encryption: gpg`, single recipient, `home/.chezmoi.yaml.tmpl:290-296`).
  - The repo tracks 44 `encrypted_*.asc` files, all ASCII-armored PGP.
  - There are no age files and no password-manager template functions. `age` and `sops` are installed as packages but chezmoi does not use them.
  - Comments in `home/dot_local/bin/executable_hermes-sync:6` and `executable_omniroute-sync:18,22` say "age", but the actual flow is `chezmoi add --encrypt` with GPG.
  - Add new secrets with `chezmoi add --encrypt <target>`.
- Two ways a secret is consumed:
  1. As a deployed file: `encrypted_<name>.asc` decrypts to `<name>` in the target (`.env` files, SSH keys, cookie jar).
  2. As a template input: another template reads it with `include (joinPath .chezmoi.sourceDir ...) | decrypt | trim`. This happens in:
     - `home/dot_claude/settings.json.tmpl`, `home/dot_codex/auth.json.tmpl`, `home/private_dot_config/opencode/opencode.json.tmpl`
     - `home/dot_zshrc.d/604-openclaude.zsh.tmpl`, `home/dot_zshrc.d/605-omniroute.zsh.tmpl`
     - `home/dot_hindsight/coding-agent.json.tmpl`, `home/private_dot_wakatime.cfg.tmpl`, `home/private_dot_config/glab-cli/private_config.yml.tmpl`
     - `home/AppData/Roaming/devin/mcp_config.json.tmpl`, `home/dot_local/opt/stacks/synapse/data/homeserver.yaml.tmpl`
- Encrypted inventory:
  - API keys: `home/dot_keys/encrypted_{omniroute-key,omniroute-key-zup,hindsight-key,wakatime-key,bulk-metadata-edit-key}.txt.asc`. These are also deployed as `~/.keys/*.txt`.
  - Shell env: `home/dot_zshrc.d/encrypted_{300-ai-api-keys,403-instivo,404-zup-keys,405-github-keys}.zsh.asc`.
  - Stack env: `home/dot_local/opt/stacks/{camofox,hindsight,ollama,omniroute,postgres,qdrant,synapse}/encrypted_dot_env.asc`.
  - Synapse: `home/dot_local/opt/stacks/synapse/encrypted_{postgres,registration-shared-secret,macaroon-secret,form-secret}-key.txt.asc` and three `home/dot_local/opt/stacks/synapse/data/encrypted_*.signing.key.asc`.
  - OmniRoute state: `home/dot_local/opt/stacks/omniroute/restore/encrypted_private_config.sql.asc` and `restore/sync/encrypted_private_{manifest.json,backup-note.txt}.asc`.
  - OpenKnowledge deploy key: `home/dot_local/opt/stacks/openknowledge/secrets/encrypted_{private_codeberg_openknowledge,codeberg_openknowledge.pub,codeberg_known_hosts}.asc`.
  - Hermes: `home/dot_hermes/encrypted_private_{dot_env,google_token.json,matrix-recovery-key.txt}.asc` and the personal document `home/dot_hermes/home/documents/encrypted_curriculo_atualizado_ats.pdf.asc`.
  - Other:
    - `home/dot_aws/encrypted_private_credentials.asc`
    - `home/dot_camofox/cookies/encrypted_linkedin.txt.asc`
    - `home/private_dot_coderabbit/encrypted_private_auth.json.asc`
    - `home/private_dot_config/glab-cli/encrypted_zup_token.txt.asc`
    - `home/private_dot_zup-worker/encrypted_token.txt.asc`
    - six `home/private_dot_ssh/encrypted_private_*.asc` files
- Plaintext secrets committed. Move them into encrypted files:
  - `home/dot_m2/settings.xml.tmpl:12`: the `<password>` of server `claro-codeartifact-claro-flex-artifacts` (an AWS CodeArtifact token).
  - `home/dot_hermes/skills/devops/linkedin-camofox-cookie-import/SKILL.md.tmpl:60`: a LinkedIn `li_at` cookie value.
- File modes: targets without the `private_` attribute are written with default permissions. That includes the decrypted `~/.keys/*.txt`, `~/.local/opt/stacks/*/.env`, the Synapse key files and `~/.camofox/cookies/linkedin.txt`. Name new secret targets with `private_`, for example `private_dot_keys/encrypted_private_<name>.asc`.
- Which machines decrypt: every machine whose ignore rules do not exclude the path. The Itau profile still renders `.keys/**`, `.hermes/**`, `.camofox/**`, `.hindsight/**`, `.ssh/**`, `.wakatime.cfg`, `.config/git/**` and `AppData/**` (`home/.chezmoiignore.tmpl:138-185`).
- Agent guardrail: Claude Code denies reads of `.env`, `.env.*` and `.secrets` (`home/dot_claude/settings.json.tmpl:23-27`). The `permissions` key appears twice in that JSON (lines 15-28 and 222-235).

## Webhooks & Callbacks

**Incoming:**
- No webhook receiver is configured in repo files.
  - Hermes `platforms.webhook` appears only as a commented example (`home/dot_hermes/config.yaml.tmpl:1609-1615`).
  - OmniRoute keeps a `webhooks` table in its DB, exported only inside the encrypted `config.sql`.
- Publicly reachable inbound endpoints through Caddy, each also on its plain-HTTP host port:
  - Matrix client and federation (`matrix.fabiosouzadev.mywire.org`, `/_matrix/*`, `/_synapse/client/*`; the federation listener is enabled in `homeserver.yaml.tmpl:25-34`)
  - Hermes gateway API (`hermes-api.*`) and dashboard (`hermes.*`)
  - OmniRoute dashboard, API and WebSocket
  - Hindsight API and MCP
  - OpenKnowledge, including `/mcp`
  - Open WebUI, Qdrant, Uptime Kuma

**Outgoing:**
- No outbound webhook URLs are configured. Outbound traffic is ordinary client API calls:
  - OmniRoute → upstream LLM providers, plus the LiteLLM and models.dev feeds
  - Hermes → Composio, Notion, Exa, Gmail IMAP/SMTP, messaging platforms, Camofox
  - Synapse → federation (`trusted_key_servers: matrix.org`) and URL previews, with private ranges blocked (`homeserver.yaml.tmpl:69-74`)
  - OpenKnowledge → Codeberg over SSH (clone and `git ls-remote` at boot, `entrypoint.sh:56,88`)
  - Uptime Kuma checks
  - telemetry from Hermes, Camofox and glab

---

*Integration audit: 2026-12-10*
