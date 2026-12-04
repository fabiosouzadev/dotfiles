---
last_mapped_commit: 03c540a4562c5dfb137d0506d41f080e78b910d4
last_mapped_at: 2026-12-04
---
<!-- refreshed: 2026-12-04 -->
# Architecture

**Analysis Date:** 2026-12-04

## System Overview

The repository is a chezmoi source state for one user's machines: personal Linux desktops (EndeavourOS/CachyOS, Ubuntu), a managed Zup laptop (WSL), a managed Itaú Windows workstation, macOS, Termux on Android and an Oracle Cloud VPS (Ubuntu 24.04, arm64). `.chezmoiroot` contains `home`, so chezmoi only reads `home/`. Everything else at the root (`ci/`, `docs/`, `.forgejo/`, `.planning/`, `README.md`, `AGENTS.md`) is never applied to a machine. On the VPS the same source state also deploys 13 Docker Compose stacks plus Dockge, with a Caddy container in front.

```text
┌──────────────────────────────────────────────────────────────────────────────┐
│ 1. Config: rendered by `chezmoi init`, stored in the machine's chezmoi config  │
│    `home/.chezmoi.yaml.tmpl` → data: settings · dirs · features · gpg · pager │
│    plus `encryption: gpg`, `gpg.recipient`, `edit.command`, `diff.pager`       │
└───────────────────────────────────────┬──────────────────────────────────────┘
                                        │ deep-merged with
                                        ▼
┌──────────────────────────────────────────────────────────────────────────────┐
│ 2. Data: every file loads on every machine   `home/.chezmoidata/**`           │
│    packages · fonts · linux.kernels · ai_tools · omniroute · repos · termux · │
│    features.{ai, ollama, idea, repos, dockge, tailscale, hermes}              │
└───────────────────────────────────────┬──────────────────────────────────────┘
                                        ▼
┌──────────────────────────────────────────────────────────────────────────────┐
│ 3. Filter on target paths                    `home/.chezmoiignore.tmpl`        │
│    by settings.osid · termux · vps · workplace "Itau" · hostname "omarchy"    │
└───────────────────────────────────────┬──────────────────────────────────────┘
                                        ▼
┌─────────────────────────┬────────────────────────────┬───────────────────────┐
│ 4a. *_before_* scripts  │ 4b. files: home/ → ~        │ 4c. *_after_* scripts │
│ `home/.chezmoiscripts/` │ dot_ · private_ · .tmpl ·   │ `home/.chezmoiscripts/`│
│ kernels, swap, drivers, │ encrypted_*.asc (GPG) ·     │ mise, CLIs, IDEA,     │
│ packages, zsh, WM,      │ `home/.chezmoiexternals/`   │ Tailscale, AI tools,  │
│ nvim/tmux builds        │                             │ repos, VPS bootstrap  │
│ guards + helpers from `home/.chezmoitemplates/` (rendered into each script)   │
└─────────────────────────┴──────────────┬─────────────┴───────────────────────┘
                                         ▼ VPS only: Dockge or `docker compose up -d`
┌──────────────────────────────────────────────────────────────────────────────┐
│ 5. Runtime: `~/.local/opt/stacks/<stack>/` from `home/dot_local/opt/stacks/`  │
│    caddy · hermes · hindsight · omniroute · openwebui · openknowledge ·       │
│    synapse · postgres · redis · qdrant · ollama · camofox · uptime-kuma       │
│    + Dockge from `home/dot_local/opt/dockge/`                                 │
└──────────────────────────────────────────────────────────────────────────────┘

Validation side path (never applies, never decrypts):
`.forgejo/workflows/validate.yml` → `ci/*.sh` renders layers 1–4 for each simulated
profile in `ci/profiles/*.yaml` and runs `docker compose config -q` on every stack.
```

VPS request routing (layer 5):

```text
clients: Claude Code, Codex, opencode, openclaude, the Hindsight coding-agents plugin, browsers
   │  HTTPS by hostname on 80/443, or plain http://<vps>:<port> (one listener per service)
   ▼
caddy container (edge-network): `home/dot_local/opt/stacks/caddy/compose.yaml.tmpl` + `Caddyfile.tmpl`
   ├─ uptime site ........... uptime-kuma:3001
   ├─ qdrant site ........... qdrant:6333
   ├─ matrix site ........... synapse:8008 ──── postgres-network ───▶ postgres (db `synapse`)
   ├─ chat site ............. openwebui:8080 ── omniroute-network ──▶ omniroute
   ├─ ok site ............... openknowledge:8080 (image built from the stack's Dockerfile)
   ├─ hermes-api site ....... hermes:8642 (gateway API)
   ├─ hermes site ........... hermes:9119 (dashboard)
   ├─ hindsight sites ....... /v1/* and /mcp/* → hindsight:8888 (API)
   │                          everything else → hindsight:9999 (control plane)
   ├─ omniroute site ........ omniroute:20128 (dashboard)
   ├─ omniroute-api site .... omniroute:20129 (OpenAI-compatible API)
   └─ :20132 ................ omniroute:20132 (live WebSocket)

service-to-service calls (Docker DNS):
   hermes    ── edge-network ───────▶ omniroute:20129/v1
   hermes    ── hindsight-network ──▶ hindsight:8888 (bank `hermes-bank`)
   hermes    ── camofox-network ────▶ camofox:9377
   hindsight ── postgres-network ───▶ postgres (db `hindsight`, pgvector extension)
   hindsight ── edge-network ───────▶ omniroute:20129/v1 (LLM provider)
   omniroute ── redis-network ──────▶ redis:6379 (quota store)
   omniroute ── qdrant-network ─────▶ qdrant:6333 (memory collection)

outside Caddy: dockge publishes :5001 and mounts docker.sock; camofox publishes :9377, :6080, :5901;
uptime-kuma publishes :3001 itself (Caddy also binds :3001); ollama only `expose`s 11434 (no route).
```

## Component Responsibilities

| Component | Responsibility | File |
|-----------|----------------|------|
| Environment detection | Probes CI, cloud IDEs, devcontainers, WSL, containers, SSH, TTY, GUI, VPS, Termux, managed hosts; builds `settings`, `dirs`, `features`, `gpg`, `pager`; sets GPG encryption | `home/.chezmoi.yaml.tmpl` |
| Static data and flags | Package/font/kernel lists, AI tool registry, Ollama/IDEA/repo settings, VPS flags | `home/.chezmoidata/` (17 files) |
| Target filter | Removes target paths per OS, Termux, VPS, Itaú workplace, `omarchy` host | `home/.chezmoiignore.tmpl` |
| Guards and helpers | Partials that render `exit 0`, logging helpers, mise activation, completion dirs, release-version helpers | `home/.chezmoitemplates/{common,linux,darwin,windows,workplace}/` |
| Bootstrap scripts | 50 run scripts: system packages, drivers, toolchains, CLIs, AI tools, VPS bootstrap | `home/.chezmoiscripts/{linux,unix,darwin,vps,windows,termux}/` |
| Upstream assets | Catppuccin themes, polybar/rofi themes, TPM, wallpapers | `home/.chezmoiexternals/*.toml.tmpl` |
| Shell | `~/.zshrc` loader plus 23 module files (19 templates, 4 encrypted) | `home/dot_zshrc.tmpl`, `home/dot_zshrc.d/` |
| App configs | `~/.config/*` (23 directories, 2 loose files) and other dotfiles | `home/private_dot_config/`, `home/dot_*` |
| Secrets | 44 GPG-armored files; key files read at render time | `home/**/encrypted_*.asc`, `home/dot_keys/` |
| AI client configs | Point coding assistants at OmniRoute and Hindsight; inject keys from `dot_keys/` | `home/dot_claude/settings.json.tmpl`, `home/dot_codex/`, `home/private_dot_config/opencode/opencode.json.tmpl`, `home/dot_zshrc.d/604-openclaude.zsh.tmpl`, `home/dot_hindsight/coding-agent.json.tmpl`, `home/dot_devin/mcp_config.json.tmpl` |
| VPS stacks | 13 compose stacks plus Dockge | `home/dot_local/opt/stacks/<stack>/`, `home/dot_local/opt/dockge/compose.yaml.tmpl` |
| Ingress | TLS termination, hostname and path routing, per-service HTTP listeners | `home/dot_local/opt/stacks/caddy/Caddyfile.tmpl` |
| State sync | Copy small Hermes/OmniRoute state back into the source state, encrypted | `home/dot_local/bin/executable_hermes-sync`, `home/dot_local/bin/executable_omniroute-sync` |
| Host user services | systemd user units for the Hermes dashboard and a source-built OmniRoute | `home/private_dot_config/private_systemd/private_user/` |
| CI | Render gate, shellcheck, fixture drift, regressions, helper tests, mutation self-test, compose validation | `.forgejo/workflows/validate.yml`, `ci/` |

## Pattern Overview

**Overall:** Layered, data-driven chezmoi source state. Environment detection runs once per `chezmoi init`, a template filter does the coarse selection, guard partials inside imperative bootstrap scripts do the fine selection, and a separately operated Docker Compose runtime runs on the VPS.

**Key Characteristics:**
- Detection is computed once, at `chezmoi init`, and every template reads it as `.settings.*`, `.dirs.*`, `.features.*`, `.gpg.*`.
- Two-tier selection: `home/.chezmoiignore.tmpl` removes whole target paths; guards from `home/.chezmoitemplates/` render `exit 0` inside scripts that are still applied.
- Lists live in data, scripts only iterate (`{{ range .packages.linux.arch.core }}`, `{{ range .ai_tools.npm }}`).
- Secrets stay GPG-encrypted in git as `encrypted_*.asc`. They are decrypted to their targets at apply time, or injected into other templates at render time with `include | decrypt`.
- On the VPS, chezmoi deploys service files only. Dockge is the only stack a script starts; everything else is started by the operator through Dockge or `docker compose up -d`.
- Validation is render-only. CI uses fixture profiles, stubs every `decrypt`, never runs `chezmoi apply` and never executes rendered scripts.

## Layers

**Configuration / environment detection:**
- Purpose: turn the host environment into data and set chezmoi options.
- Location: `home/.chezmoi.yaml.tmpl`
- Contains: CI probes (lines 17-28), cloud IDE and devcontainer probes (31-36), hostname normalization (39-47), profile/managed/workplace (50-60), WSL (63), container heuristics (66-80), SSH/TTY/display (83-89), WSL GUI probe behind `CHEZMOI_SKIP_SHELL_PROBES` (92-97), `CHEZMOI_FORCE_GUI`/`CHEZMOI_FORCE_HEADLESS` (100-110), VPS detection (113-127), Termux (130), derived `ephemeral`/`headless`/`interactive` (133-139), `osid` (143-146), hardware hints (149-151), `dirs` (155-167), environment-derived `features` (171-195), GPG binary (205-213), pager (216-221), TTY-only debug print (229-247), `data` dict (250-284), `edit`/`encryption`/`gpg`/`diff` (287-299).
- Depends on: chezmoi built-ins (`.chezmoi.os`, `.chezmoi.osRelease`, `.chezmoi.kernel`, `.chezmoi.hostname`), environment variables, `sh` probes on Linux only.
- Used by: every template, the ignore filter and every script.

**Data:**
- Purpose: static lists and flags that are not environment-derived.
- Location: `home/.chezmoidata/` (root topic files plus `darwin/`, `linux/`, `linux/packages/`, `termux/`, `vps/`, `windows/`).
- Contains: `features.ai.*` and `ai_tools.{npm,curl,github}` (`ai_tools.yaml`), `features.ollama.*` (`ollama.yaml`), `features.idea.*` (`idea.yaml`), `features.repos.*` and `repos.*` (`repos.json`), `omniroute.install.*` (`omniroute.yaml`), `packages.linux.{arch,ubuntu,wm}`, `packages.homebrew`, `packages.macports`, `packages.windows.{winget,scoop}`, `fonts.<os>.nerdfonts`, `linux.{arch,cachyos}.kernels`, `termux.*`, `features.{dockge,tailscale,hermes.*}` (`vps/features.yaml`).
- Depends on: nothing. chezmoi reads every file under `.chezmoidata/` on every machine, whatever the subdirectory.
- Used by: scripts and templates. The `features` maps from data and from the config template are deep-merged into one `.features` namespace.

**Filter:**
- Purpose: decide which target paths exist for this machine.
- Location: `home/.chezmoiignore.tmpl`
- Contains: non-Linux block (4-10: Linux scripts, `.mozilla`, `.config/systemd`), non-Windows (12-17), non-macOS (19-23), Windows drops shell files and `unix/` scripts (25-30), non-Termux (34-37), VPS block (41-80), non-VPS drops `vps/` scripts and both sync tools (82-86), `omarchy` hostname block (90-135), Itaú workplace block that drops all scripts and most configs (138-186).
- Depends on: config data and `.chezmoidata`.
- Used by: chezmoi when it builds the target state, and by `ci/render.sh gate`, which renders this template per profile and matches the patterns against `chezmoi target-path` output.

**Template library:**
- Purpose: shared partials included by scripts with `{{ template "<dir>/<name>" . }}`. Inside a `range`, pass `$` instead of `.`.
- Location: `home/.chezmoitemplates/`
- Contains: `common/script_helper` (`set -euo pipefail` plus `info`/`warn`/`error`/`success`), `common/script_is_not_ephemeral`, `common/script_is_not_headless`, `common/script_eval_mise`, `common/script_validate_completions_path`, `common/script_release_helpers` (`require_jq`, `github_latest_tag`, `gitlab_latest_tag`), `common/caddyfile_hermes` (defines `caddyfile/hermes`, never invoked), `darwin/script_darwin_only`, `linux/script_linux_only`, `linux/script_ubuntu_only`, `linux/script_arch_based_only`, `windows/script_windows_only`, `workplace/script_is_vps`, `workplace/script_is_not_vps`, `workplace/script_is_zup`, `workplace/script_is_not_zup`, `workplace/script_is_instivo`.
- Depends on: `.settings.*`, `.chezmoi.os`.
- Used by: 44 of the 50 scripts. The exceptions are the three `termux/` scripts and three of the four `windows/` scripts.

**Script execution:**
- Purpose: imperative installation and system configuration.
- Location: `home/.chezmoiscripts/<platform>/`: `linux/` (24), `unix/` for Linux and macOS (10), `darwin/` (5), `vps/` (4), `windows/` (4, PowerShell), `termux/` (3).
- Contains: 17 `run_once_before_`, 24 `run_once_after_`, 4 `run_onchange_before_`, 5 `run_onchange_after_`.
- Depends on: data, guards, network access and the package managers on the host.
- Used by: `chezmoi apply`.

**File deployment:**
- Purpose: write dotfiles and app configs into `~`.
- Location: everything else under `home/`: `dot_zshrc.d/`, `private_dot_config/`, `dot_hermes/`, `dot_keys/`, `dot_local/`, `private_dot_ssh/` and the rest.
- Contains: static files, `.tmpl` templates, `encrypted_*.asc` files decrypted with GPG.
- Depends on: the filter, GPG and the private key for every `encrypted_*` target.
- Used by: shells, applications, containers. The VPS stacks mount `~/.hermes`, `~/.camofox/*` and the stack directories.

**Externals:**
- Purpose: pull upstream assets into target paths during the file phase.
- Location: `home/.chezmoiexternals/`. Active entries: `atuin.toml.tmpl`, `git.toml.tmpl`, `i3.toml.tmpl` (Linux only), `tmux.toml.tmpl` (git-repo), `wallpapers.toml.tmpl` (skipped when ephemeral or headless). `firefox.toml.tmpl` and `icons.toml.tmpl` are fully commented out.
- Depends on: network; `refreshPeriod = "168h"` on most entries.
- Used by: atuin, delta, polybar, rofi, tmux.

**VPS service runtime:**
- Purpose: long-running services on the Oracle VPS.
- Location: `home/dot_local/opt/stacks/<stack>/compose.yaml.tmpl` deployed to `~/.local/opt/stacks/`; Dockge at `home/dot_local/opt/dockge/compose.yaml.tmpl` with `DOCKGE_STACKS_DIR` pointing at the stacks directory.
- Contains: one compose file per stack. Secrets come from `encrypted_dot_env.asc` (deployed as `.env`) or from `include | decrypt` inside a template (`home/dot_local/opt/stacks/synapse/data/homeserver.yaml.tmpl` lines 15-18). Extra files: `omniroute/Dockerfile` (not referenced by its compose), `openknowledge/{Dockerfile,entrypoint.sh,secrets/}`, `postgres/init-databases.sh` (creates the `hindsight` database with the `vector` extension, and the `synapse` database), `synapse/data/`, `omniroute/restore/`.
- Depends on: Docker Engine and the compose plugin installed by hand (no Ubuntu data entry or VPS script installs Docker), and the external network `edge-network` created by hand. Stacks that create named networks must start before the stacks that use them: `postgres-network` (postgres), `redis-network` (redis), `qdrant-network` (qdrant), `camofox-network` (camofox), `hindsight-network` (hindsight), `omniroute-network` (omniroute).
- Used by: AI clients on every machine and the Hermes agent.

**Ingress:**
- Purpose: TLS and routing to containers by service name.
- Location: `home/dot_local/opt/stacks/caddy/Caddyfile.tmpl` (no template actions) and `home/dot_local/opt/stacks/caddy/compose.yaml.tmpl` (`caddy:alpine`; publishes 80, 443, 443/udp and 3001, 6333, 8008, 8084, 8085, 8642, 9119, 9999, 20128, 20129, 20132).
- Contains: a `(common)` snippet (zstd/gzip, security headers, JSON logs to stdout; lines 1-15). Each site block lists public hostnames plus an `http://:<port>` listener. The Hindsight block (lines 58-72) sends `/v1/*` and `/mcp/*` to `hindsight:8888` and everything else to `hindsight:9999` (Phase 2 decision D-09, commit `12bdda1`).
- Depends on: `edge-network` membership of each upstream container.
- Used by: all external clients. `home/.chezmoiscripts/vps/run_once_after_530-install-caddy.sh.tmpl` separately installs Caddy on the host through apt and opens 80/443 in `ufw`. Ports published by Docker bypass `ufw`.

**State sync:**
- Purpose: version small, stable service state without versioning runtime databases.
- Location: `home/dot_local/bin/executable_hermes-sync`, `home/dot_local/bin/executable_omniroute-sync` (deployed only on the VPS, `home/.chezmoiignore.tmpl` lines 82-86).
- Contains: `export`/`push`/`pull`/`status`/`doctor` subcommands (`omniroute-sync` adds `fix-permissions`); `push` runs `chezmoi add --encrypt` on config, `.env`, manifests and a selective SQL dump. OmniRoute output lives in `home/dot_local/opt/stacks/omniroute/restore/`.
- Depends on: `chezmoi`, GPG, `python3` (`hermes-sync export`).
- Used by: the operator on the VPS; the `hermes-sync-*` aliases in `home/dot_zshrc.d/606-hermes.zsh.tmpl`.

**CI / validation:**
- Purpose: block template, script and compose regressions on every push.
- Location: `.forgejo/workflows/validate.yml`, `ci/`.
- Contains: job `templates` (`ci/bootstrap-tools.sh`, `ci/render.sh gate`, `ci/check-regressions.sh`, `ci/test-release-helpers.sh`, `ci/self-test.sh`) and job `compose` (`ci/bootstrap-tools.sh`, `ci/compose-config.sh`), both on the hosted `codeberg-small` runner.
- Depends on: pinned chezmoi 2.74.2, shellcheck 0.11.0, jq 1.8.2 and docker-compose 5.8.0, downloaded with SHA-256 checks by `ci/bootstrap-tools.sh`; fixtures in `ci/profiles/{linux-arch,linux-user,vps,macos,termux}.yaml`.
- Used by: every push to `main` and manual dispatch.

## Data Flow

### Primary Request Path: `chezmoi init` / `chezmoi apply`

1. `chezmoi init --apply fabiosouzadev` (`README.md` lines 17-35) clones the repo and renders `home/.chezmoi.yaml.tmpl` into the machine's chezmoi config. The `data:` block holds the computed `settings`, `dirs`, `features`, `gpg` and `pager` (`home/.chezmoi.yaml.tmpl:250-284`). GPG is configured at `:290-295`.
2. `chezmoi apply` (or `chezmoi update`) reads that stored data, merges every file in `home/.chezmoidata/`, and renders `home/.chezmoiignore.tmpl` to get the excluded target paths (`home/.chezmoiignore.tmpl:1-186`).
3. Before phase: every applicable `run_*_before_*` script runs, sorted by target path. Examples: `home/.chezmoiscripts/linux/run_once_before_100-install-linux-kernels.sh.tmpl` through `run_once_before_224-compile-tmux.tmpl`, Windows `run_onchange_before_201/202`, Termux `run_once_before_099`.
4. File phase: templates render, `encrypted_*.asc` files decrypt through GPG, externals download (`home/.chezmoiexternals/*.toml.tmpl`), and everything is written to `~` with attribute-derived names and permissions.
5. After phase: `run_*_after_*` scripts run (`linux/504`…`655`, `unix/503`…`605`, `vps/505`…`532`, `darwin/501`…`530`, `termux/100-101`, `windows/528-530`).
6. VPS only: `home/.chezmoiscripts/vps/run_once_after_505-install-dockge.sh.tmpl:13-21` runs `docker compose up -d` in `~/.local/opt/dockge`. The other stacks exist as files in `~/.local/opt/stacks/` until started.

### Render-time Secret Injection

1. A template sets a path into the source dir: `{{- $omniroute_key := joinPath .chezmoi.sourceDir "dot_keys" "encrypted_omniroute-key.txt.asc" -}}` (`home/dot_zshrc.d/605-omniroute.zsh.tmpl:3`).
2. Context-dependent keys switch the path before use: Zup machines use `encrypted_omniroute-key-zup.txt.asc` (`home/dot_zshrc.d/605-omniroute.zsh.tmpl:4-6`, `home/dot_claude/settings.json.tmpl:1-4`, `home/dot_codex/auth.json.tmpl`).
3. `{{ include $omniroute_key | decrypt | trim }}` writes the plaintext into the rendered target (`home/dot_zshrc.d/605-omniroute.zsh.tmpl:7`).
4. Other consumers: `home/dot_hindsight/coding-agent.json.tmpl:5`, `home/private_dot_config/opencode/opencode.json.tmpl:20`, `home/dot_zshrc.d/604-openclaude.zsh.tmpl:117`, `home/private_dot_wakatime.cfg.tmpl:3`, `home/dot_devin/mcp_config.json.tmpl:38`, `home/private_dot_config/glab-cli/private_config.yml.tmpl:78`, `home/dot_local/opt/stacks/synapse/data/homeserver.yaml.tmpl:41,59,62,63`.
5. CI swaps the whole pipeline for `"ci-placeholder-secret"` before rendering (`ci/render.sh:96` and `:406`) and exits 2 if any `decrypt` survives (`:99-103`, `:408-411`).

### Shell Startup

1. `~/.zshrc` (`home/dot_zshrc.tmpl`) sets `ZDOTDIR=$HOME` and sources `~/.zshrc.d/*.zsh` in glob (alphabetical) order.
2. Decrypted modules drop `encrypted_` and `.asc` and interleave by number: `300-ai-api-keys`, `403-instivo`, `404-zup-keys`, `405-github-keys`.
3. Conditional modules render empty when they don't apply: `312-source-composio.zsh.tmpl` (VPS with `features.hermes.enabled` and `features.hermes.composio.enabled`), `504-zup.zsh.tmpl` (workplace `Zup`), `termux.zsh.tmpl` (Termux).
4. `999-autoload-compinit` is the last numbered module; `termux.zsh` sorts after the digits.
5. `home/dot_zprofile.tmpl` only adds the MacPorts `PATH` on macOS. `home/dot_bashrc` is a standalone bashrc and does not read `~/.zshrc.d/`.

### VPS Request Path (Hindsight example)

1. The Hindsight coding-agents plugin (installed by `ai_tools.npm` entry `hindsight-coding-agent`) reads `~/.hindsight/coding-agent.json` from `home/dot_hindsight/coding-agent.json.tmpl`: `apiUrl` (line 4) is a public HTTPS Hindsight hostname, and `bankIdTemplate` is `coding-agent::{gitProject}` (line 7). This repo's bank is `coding-agent::chezmoi` (`AGENTS.md`).
2. The Caddy container terminates TLS and applies `(common)` (`home/dot_local/opt/stacks/caddy/Caddyfile.tmpl:1-15`).
3. The Hindsight site block routes `/v1/*` and `/mcp/*` to `hindsight:8888` and the rest to `hindsight:9999` (`Caddyfile.tmpl:58-72`).
4. Hindsight (`home/dot_local/opt/stacks/hindsight/compose.yaml.tmpl`, image `ghcr.io/vectorize-io/hindsight:1.2.3`) stores memory in PostgreSQL with pgvector (`:33-38`, through `postgres-network` to the `postgres` stack, `pgvector/pgvector:pg18`). It calls its LLM through OmniRoute's OpenAI-compatible endpoint `http://omniroute:20129/v1` (`:47-57`) and exposes MCP tools `retain,recall,reflect` (`:88-89`).
5. The Hermes agent reaches Hindsight internally at `http://hindsight:8888` with bank `hermes-bank` (`home/dot_hermes/hindsight/private_config.json.tmpl`).

### VPS State Sync (reverse direction)

1. On the VPS, `hermes-sync push` or `omniroute-sync push` exports state and runs `chezmoi add --encrypt` into the source state (`home/dot_local/bin/executable_hermes-sync:237`, `home/dot_local/bin/executable_omniroute-sync:1046`).
2. The tools print the suggested `git add`/`commit`/`push`. The `hermes-sync-push` alias chains `hermes-sync push && cd {{ .chezmoi.sourceDir }} && git add . && git commit … && git push` (`home/dot_zshrc.d/606-hermes.zsh.tmpl`).
3. Restore: `chezmoi apply` materializes the decrypted files, then `*-sync pull` imports the selective state. SQLite databases, logs, caches and sessions are excluded by design.

### CI Validation

1. A push to `main` or a manual dispatch triggers `.forgejo/workflows/validate.yml` (concurrency group per ref; env `CI_FORCE_PINNED=1`, `CI_TOOLS_DIR=/tmp/dotfiles-ci-tools`).
2. `ci/render.sh gate` generates a base config from `home/.chezmoi.yaml.tmpl` with `CHEZMOI_SKIP_SHELL_PROBES=1 … execute-template --init --stdinisatty=false` (`ci/render.sh:48-63`). It then checks fixture key drift for `settings`, `dirs`, `features`, `gpg` (`:258-282`), renders the ignore file per profile (`:289-310`), maps candidates with `chezmoi target-path` (`:330-365`), renders each one with `--override-data-file ci/profiles/<profile>.yaml` (`:417-427`), and runs `shellcheck --shell=bash --severity=warning` on rendered `.chezmoiscripts/*` (not `.ps1`) and `*.sh` targets (`:434-457`).
3. `ci/check-regressions.sh` asserts 13 behaviors on rendered output (A4, A5, M2 ×3, M4, B7, HW-103, HW-104, REL04 ×4). `ci/test-release-helpers.sh` runs 9 hermetic cases against a fake `curl`. `ci/self-test.sh` applies 7 mutations to throwaway copies and proves each gate goes red.
4. Job `compose`: `ci/compose-config.sh` renders every `compose.yaml.tmpl` under `home/dot_local/opt` (14 files) with the `vps` profile, creates an empty `.env`, and runs `docker compose config -q`.

**State Management:**
- Per machine: the chezmoi config `data` (frozen at the last `chezmoi init`) and chezmoi's persistent state (`scriptState` holds content hashes for `run_once_`; `run_onchange_` compares rendered content). `chezmoi state delete-bucket --bucket=scriptState` forces `run_once_` scripts to run again.
- In git: encrypted Hermes state (`home/dot_hermes/encrypted_private_*.asc`), the OmniRoute config dump and manifests (`home/dot_local/opt/stacks/omniroute/restore/`), stack `.env` files and Synapse keys.
- On the VPS only: named volumes (`postgres_data`, `qdrant_data`, `redis-data`, `openwebui_data`, `openknowledge-data`, `ollama_data`, `caddy_data`, `caddy_config`) and bind mounts (`~/.local/opt/stacks/omniroute/data`, `~/.hermes` → `/opt/data` in the Hermes container, `~/.camofox/{profiles,cookies,traces}`, `~/.local/share/apps/{dockge,uptime-kuma}`, `synapse/data` → `/data`). None of these is backed up by the repo.

## Key Abstractions

**Environment settings (`.settings`):**
- Purpose: one boolean/string map describing the machine.
- Examples: `home/.chezmoi.yaml.tmpl:250-276`; consumers such as `home/.chezmoitemplates/workplace/script_is_vps`, `home/private_dot_config/git/config.tmpl` (include by `workplace`/`vps`).
- Pattern: `profile` is `personal` by default (or `CHEZMOI_PROFILE`), `work` on managed hosts, and `vps` when VPS detection matches; VPS detection runs last and wins. `osid` is `linux-<distro id>` on Linux and the OS name elsewhere. VPS guards read `settings.vps`, not `settings.profile`, so `CHEZMOI_PROFILE=vps` alone doesn't enable VPS scripts; use `CHEZMOI_VPS`.

**Feature flags (`.features`):**
- Purpose: switch optional installs and config blocks.
- Examples: environment-derived `sudo`, `systemd`, `runtime.background_services`, `kernels.install` (false), `rtl8821ce.install`, `i3`, `niri`, `ollama.{install (false), mode}` (`home/.chezmoi.yaml.tmpl:180-195`); static `features.ai.*` (`home/.chezmoidata/ai_tools.yaml:1-7`), `features.hermes.*`, `features.tailscale.enabled`, `features.dockge.install` (`home/.chezmoidata/vps/features.yaml`).
- Pattern: a deep merge of the config `data` and `.chezmoidata`. Missing keys are render errors, so use `hasKey`/`dig` for optional keys.

**Guard partial:**
- Purpose: skip a script at render time.
- Examples: `home/.chezmoitemplates/common/script_is_not_ephemeral`, `home/.chezmoitemplates/linux/script_arch_based_only` (accepts only `endeavouros`/`cachyos` on purpose, reason documented in the file), `home/.chezmoitemplates/workplace/script_is_instivo` (always exits; legacy, Phase 1 D-01).
- Pattern: `{{ if <condition> }}exit 0{{ end }}` near the top of the script. `script_is_vps`/`script_is_not_vps` call `info`, so they must come after `common/script_helper`. The `exit 0` also works in PowerShell (`home/.chezmoiscripts/windows/run_once_after_528-install-glab.ps1.tmpl:4`).

**Data-driven installer:**
- Purpose: keep tool and package lists out of script code.
- Examples: `home/.chezmoiscripts/unix/run_once_after_590-install-ai-tools.sh.tmpl` (ranges `ai_tools.npm|curl|github`, resolves `feature_flag` to `features.ai.*` or `composio.install`, honors `block_on_workplace`, writes `completions_cmd` output to `~/.local/share/zsh/site-functions/`), `home/.chezmoiscripts/linux/run_onchange_before_201-install-arch-packages.sh.tmpl`, `home/.chezmoiscripts/linux/run_onchange_before_202-install-ubuntu-packages.sh.tmpl` (skips `gui`/`not_in_repos` packages and all PPAs/sources/debs on the VPS).
- Pattern: inside `{{ if }}`, reassign with `=`, never `:=` (fixed bug M2, guarded by `ci/check-regressions.sh` `c_m2_*`).

**`run_onchange_` trigger:**
- Purpose: re-run an installer when its data changes.
- Examples: Linux package scripts embed the rendered list in the script body; Windows scripts embed `# Hash: {{ .packages.windows.winget | toJson | sha256sum }}` (`home/.chezmoiscripts/windows/run_onchange_before_201-install-winget-packages.ps1.tmpl:4`).
- Pattern: the rendered script content must change when the input changes. `home/.chezmoiscripts/darwin/run_onchange_after_502-install-darwin-packages-homebrew.sh.tmpl` reads `~/.config/homebrew/Brewfile` from disk and embeds neither the list nor a hash.

**Release helpers:**
- Purpose: discover the latest version without `curl | grep | sed`.
- Examples: `home/.chezmoitemplates/common/script_release_helpers` (`require_jq` downloads pinned jq 1.8.2 with SHA-256 if missing; `github_latest_tag OWNER/REPO` sends `GITHUB_TOKEN` only as a header; `gitlab_latest_tag PROJECT_ID`; tags validated by regex). Used by `unix/run_once_after_529-install-lazygit.sh.tmpl`, `unix/run_once_after_536-install-atuin.sh.tmpl`, `unix/run_once_after_528-install-glab.sh.tmpl`, `linux/run_once_after_504-install-ollama.sh.tmpl`, `darwin/run_once_after_504-install-ollama-darwin.sh.tmpl`.
- Pattern: include right after `common/script_helper`. Call as `TAG=$(github_latest_tag owner/repo) || exit 1`, then check that `TAG` is non-empty (see Error Handling).

**Encrypted asset:**
- Purpose: keep secrets in a public repo.
- Examples: `home/dot_zshrc.d/encrypted_300-ai-api-keys.zsh.asc`, `home/dot_local/opt/stacks/hindsight/encrypted_dot_env.asc`, `home/dot_keys/encrypted_hindsight-key.txt.asc`, `home/private_dot_ssh/encrypted_private_id_ed25519_vps.asc`.
- Pattern: two consumption modes. (a) Deployed as its own target, decrypted (`~/.zshrc.d/300-ai-api-keys.zsh`, a stack's `.env`). (b) Read by another template through `include | decrypt`. `home/dot_keys/` files are used both ways: they deploy to `~/.keys/` and other templates read them. Agents never read, decrypt, edit or create these files (`AGENTS.md`, Phase 1 D-09).

**Stack:**
- Purpose: one Docker Compose project per service.
- Examples: `home/dot_local/opt/stacks/hindsight/compose.yaml.tmpl`, `home/dot_local/opt/stacks/omniroute/compose.yaml.tmpl`, `home/dot_local/opt/stacks/openknowledge/compose.yaml.tmpl` (Compose `secrets:` from `./secrets/`).
- Pattern: `container_name` equals the service name, which is also the Caddy upstream; `expose:` for internal ports; join the external `edge-network` when Caddy routes to it; host paths from `{{ .chezmoi.homeDir }}`.

**CI profile fixture:**
- Purpose: simulate a machine without its hardware or OS.
- Examples: `ci/profiles/vps.yaml` (Ubuntu arm64 `instance-ci`), `ci/profiles/linux-arch.yaml` (EndeavourOS, Ollama root), `ci/profiles/linux-user.yaml` (managed Zup WSL, Ollama user), `ci/profiles/macos.yaml`, `ci/profiles/termux.yaml` (`os: android`).
- Pattern: overrides `chezmoi.*` built-ins plus every `settings`/`dirs`/`features`/`gpg` key. `bash ci/render.sh drift` fails when `home/.chezmoi.yaml.tmpl` gains a key that a fixture lacks.

## Entry Points

**Bootstrap (`chezmoi init --apply fabiosouzadev`):**
- Location: `README.md` lines 17-35; config template `home/.chezmoi.yaml.tmpl`.
- Triggers: the user on a new machine.
- Responsibilities: clone, generate the config (detection), then a full apply.

**`chezmoi apply` / `chezmoi update`:**
- Location: source state `home/` (via `.chezmoiroot`).
- Triggers: the user.
- Responsibilities: filter, run scripts, write files, fetch externals. Changes to `home/.chezmoi.yaml.tmpl` take effect only after `chezmoi init`.

**Interactive shell:**
- Location: `home/dot_zshrc.tmpl` → `~/.zshrc` → `~/.zshrc.d/*.zsh`.
- Triggers: a new zsh.
- Responsibilities: environment, plugins (zinit), aliases, AI client variables.

**CI workflow:**
- Location: `.forgejo/workflows/validate.yml`.
- Triggers: push to `main`, `workflow_dispatch`.
- Responsibilities: run the `templates` and `compose` jobs. Locally: `bash ci/bootstrap-tools.sh && bash ci/render.sh gate`; single file: `bash ci/render.sh one <profile> <file> [override-json]`.

**VPS services:**
- Location: `home/dot_local/opt/dockge/compose.yaml.tmpl` (started by `home/.chezmoiscripts/vps/run_once_after_505-install-dockge.sh.tmpl`), `home/dot_local/opt/stacks/<stack>/compose.yaml.tmpl`.
- Triggers: the operator through Dockge (host port 5001) or `docker compose up -d`.
- Responsibilities: run the services; Caddy is the HTTP entry.

**Sync tools:**
- Location: `home/dot_local/bin/executable_hermes-sync`, `home/dot_local/bin/executable_omniroute-sync`.
- Triggers: the operator on the VPS.
- Responsibilities: export or restore selective state through the encrypted source state.

**Host user services:**
- Location: `home/private_dot_config/private_systemd/private_user/hermes-dashboard.service.tmpl`, `omniroute.service.tmpl`.
- Triggers: manual `systemctl --user enable --now` (no script enables them). Deployed on every Linux machine.
- Responsibilities: a host-native Hermes dashboard on port 9119; OmniRoute from a source checkout in `~/.local/src/OmniRoute` with mise's Node.

## Architectural Constraints

- **Threading:** Not applicable. chezmoi runs scripts one at a time in a single process; containers are independent processes.
- **Global state:** the per-machine chezmoi config data (from `home/.chezmoi.yaml.tmpl`) and chezmoi's persistent state (`scriptState`). Docker's external `edge-network` is shared global state on the VPS.
- **Circular imports:** Not applicable. Partials in `home/.chezmoitemplates/` don't include each other.
- **Config is frozen at init:** detection values (`headless`, `ssh`, `tty`, `guiAvailable`…) reflect the environment of the last `chezmoi init`. A new key in `home/.chezmoi.yaml.tmpl` needs `chezmoi init` on every machine and a matching key in all five `ci/profiles/*.yaml` files.
- **`.chezmoidata` is global:** `home/.chezmoidata/vps/features.yaml` and `termux/data.yaml` load everywhere, and the `.chezmoidata/<os>/**` lines in `home/.chezmoiignore.tmpl` have no effect. `features.tailscale.enabled: true` also enables `home/.chezmoiscripts/unix/run_once_after_556-configure-tailscale.sh.tmpl` on personal Linux and macOS machines.
- **Ignore patterns match target names:** a script's target path drops `run_once_before_`-style prefixes and `.tmpl` but keeps its directory (`.chezmoiscripts/linux/216-install-wm.sh`). The per-script lines in the VPS block (`home/.chezmoiignore.tmpl` lines 44-73) use source names and match nothing. On the VPS, those scripts are stopped by their own inline `{{ if .settings.vps }}exit 0{{ end }}` checks (`207`, `216`, `223`, `224`, `506`) or by other guards. `home/.chezmoiscripts/linux/run_once_before_205-configure-keyboard-xorg.sh.tmpl` has neither and runs there.
- **Profile filtering stops at scripts:** the only VPS-specific file filtering is `vps/` scripts and the two sync tools (`home/.chezmoiignore.tmpl` lines 82-86). `~/.local/opt/stacks/**` and `~/.local/opt/dockge/**`, including the decrypted stack `.env` files, are excluded only by the Itaú and `omarchy` blocks (`.local/**`). `~/.hermes/**`, `~/.keys/**`, `~/.camofox/**` and `~/.devin/**` are not excluded on any profile.
- **Script order:** within each phase, chezmoi sorts scripts by target path, so the directory sorts before the number: `darwin/` → `linux/` → `termux/` → `unix/` → `vps/` → `windows/`. `linux/504-install-ollama` runs before `unix/503-install-mise`, and `unix/590`/`unix/605` run before `vps/505`. `once` versus `onchange` decides whether a script runs, not when. `README.md` line 70 lists `run_onchange_before_*` ahead of `run_once_before_*`, which does not match how chezmoi orders them.
- **`run_once_` is content-keyed:** a script runs again whenever its rendered content changes, including when a guard's outcome or embedded data changes. A failed script is not recorded and runs on the next apply.
- **Strict templates:** chezmoi renders with `missingkey=error`; `| default` doesn't catch a missing intermediate key. A script that renders empty or whitespace-only is not executed.
- **Secrets rule:** never touch `encrypted_*.asc` (`AGENTS.md`). A change that needs a new or modified secret becomes a manual user step. CI must keep stubbing `decrypt` (`ci/render.sh:96`, `:406`). Do not use `chezmoi managed` in CI: it downloads the externals archives (`.planning/phases/01-apply-em-todo-perfil-e-ci/01-01-PLAN.md` line 123); use `chezmoi target-path`.
- **Line endings:** `.gitattibutes` is misspelled, so git ignores it and no attribute file enforces LF. `ci/render.sh` strips `\r` (`tr -d '\r'`) before rendering. Keep scripts LF; bash fails on CRLF.
- **Windows paths:** derive paths with `joinPath` and normalize with `| replace "\\" "/"` (`home/.chezmoi.yaml.tmpl:155-167`). Shell probes run only on Linux (`:74-77`).
- **Docker exposure:** host ports published by compose files bypass `ufw`. On the VPS, the Oracle security list is the only outer filter (`.planning/phases/02-rede-da-vps-com-caddy-e-tailscale/02-CONTEXT.md`, Established Patterns). Phase 2 decisions D-01 to D-08 in that file define the target exposure map.

## Anti-Patterns

### Per-script ignore entries written with source names

**What happens:** `home/.chezmoiignore.tmpl` lines 44-73 list files like `.chezmoiscripts/linux/run_once_before_216-install-wm.sh.tmpl`, plus `.chezmoidata/linux/fonts.yaml`.
**Why it's wrong:** ignore patterns match target paths (`.chezmoiscripts/linux/216-install-wm.sh`) and `.chezmoidata` is never a target, so these lines do nothing and give a false sense of exclusion.
**Do this instead:** exclude with target names or directory globs (`.chezmoiscripts/vps/**`, as at line 83), or add an inline `{{ if .settings.vps }}exit 0{{ end }}` like `home/.chezmoiscripts/linux/run_once_before_216-install-wm.sh.tmpl:10-13`. Refer to deployed files by target name too: `home/.chezmoiscripts/termux/run_once_after_100-termux-ssh-setup.sh.tmpl` and `home/.chezmoidata/termux/data.yaml` use the source-style name `private_readonly_ssh-key-oracle-dev-2.key`; the deployed file is `~/.ssh/ssh-key-oracle-dev-2.key`.

### Machine-specific absolute paths in shared templates

**What happens:** `/home/ubuntu/...` in `home/dot_local/opt/stacks/uptime-kuma/compose.yaml.tmpl` and in the Hermes mount of `home/dot_local/opt/dockge/compose.yaml.tmpl`; a fixed `/home/<work-user>/...` in the hook commands of `home/dot_claude/settings.json.tmpl`; `C:\Users\...\AppData\Roaming\npm\...` in `home/dot_devin/mcp_config.json.tmpl`.
**Why it's wrong:** these files deploy on machines with other home directories and break there.
**Do this instead:** use `{{ .chezmoi.homeDir }}` (`home/dot_local/opt/stacks/hermes/compose.yaml.tmpl:13-16`) or `.dirs.*`, and gate OS-specific content with `{{ if eq .chezmoi.os "windows" }}`.

### Hardcoded VPS address and hostnames

**What happens:** a literal public IP is repeated in `home/dot_claude/settings.json.tmpl`, `home/dot_codex/private_config.toml.tmpl`, `home/dot_zshrc.d/604-openclaude.zsh.tmpl`, `home/private_dot_config/opencode/opencode.json.tmpl`, `home/private_dot_ssh/private_known_hosts.tmpl` and `LIVE_WS_ALLOWED_HOSTS` in `home/dot_local/opt/stacks/omniroute/compose.yaml.tmpl`. DDNS hostnames are repeated across `Caddyfile.tmpl`, the OmniRoute, OpenKnowledge and Synapse composes, `homeserver.yaml.tmpl`, `coding-agent.json.tmpl` and `home/.chezmoidata/termux/data.yaml`.
**Why it's wrong:** a host change means editing many files, and the values are published in a public repo.
**Do this instead:** keep them in variables under `home/.chezmoidata/vps/` and render them everywhere (requirement HYG-01, Phase 2). Keep the Matrix `server_name` domain unchanged; changing it breaks Matrix user identities.

### `run_onchange_` script that doesn't embed its inputs

**What happens:** `home/.chezmoiscripts/darwin/run_onchange_after_502-install-darwin-packages-homebrew.sh.tmpl` runs `brew bundle` against `~/.config/homebrew/Brewfile` (rendered from `home/private_dot_config/homebrew/Brewfile.tmpl`).
**Why it's wrong:** editing `[packages.homebrew]` in `home/.chezmoidata/darwin/packages.toml` updates the Brewfile but leaves the script unchanged, so it never re-runs.
**Do this instead:** embed a hash of the inputs, as in `home/.chezmoiscripts/windows/run_onchange_before_202-install-scoop-packages.ps1.tmpl:4`: `# Hash: {{ .packages.homebrew | toJson | sha256sum }}`.

### Orphan artifacts that look live

**What happens:** `home/.chezmoitemplates/common/caddyfile_hermes` defines `caddyfile/hermes` with keys that don't exist (`.features.ai.hermes.dashboard.*`) and nothing invokes it. `home/.chezmoidata/omniroute.yaml` (`omniroute.install.*`) is read by no template. `home/dot_local/opt/stacks/omniroute/Dockerfile` is unused (the compose sets `image:`). `home/private_dot_config/git/config.agents.inc.tmpl` is not included by `home/private_dot_config/git/config.tmpl`.
**Why it's wrong:** planners extend dead code, and invoking `caddyfile/hermes` fails rendering with `map has no entry for key`.
**Do this instead:** route services in `home/dot_local/opt/stacks/caddy/Caddyfile.tmpl`, pin OmniRoute versions in its compose `image:`, and wire up or delete orphans as part of the change that touches them. Phase 4 (`.planning/ROADMAP.md`) covers the OmniRoute version source and the orphan Dockerfile.

### Enabling units the repo doesn't ship

**What happens:** `home/.chezmoiscripts/vps/run_once_after_531-install-agentmemory.sh.tmpl:26-27` and `run_once_after_532-install-camofox.sh.tmpl:36-37` run `systemctl --user enable --now agentmemory.service || true` and `camofox.service`. Neither unit exists in `home/private_dot_config/private_systemd/private_user/`.
**Why it's wrong:** `|| true` hides the failure; the run_once script is recorded as done and the service never starts.
**Do this instead:** ship the unit as `home/private_dot_config/private_systemd/private_user/<name>.service.tmpl` (pattern: `omniroute.service.tmpl`), and reserve `|| true` for genuinely optional steps.

### Treating `.chezmoidata/<platform>/` as platform-scoped

**What happens:** VPS flags live in `home/.chezmoidata/vps/features.yaml`, which suggests they apply only on the VPS.
**Why it's wrong:** chezmoi loads every data file everywhere, so the flags are true on all machines.
**Do this instead:** combine the flag with a guard: `workplace/script_is_vps` in scripts, or `{{ if and .settings.vps .features.hermes.enabled }}` in templates (`home/dot_zshrc.d/312-source-composio.zsh.tmpl:1`).

## Error Handling

**Strategy:** Fail fast inside a script and skip cleanly outside its scope. A skipped script exits 0 at render time; a real failure exits non-zero and aborts `chezmoi apply`.

**Patterns:**
- `common/script_helper` starts with `set -euo pipefail`. 32 of the 46 bash scripts also set it explicitly before the guards. The Termux scripts don't use the helper and set it themselves.
- PowerShell scripts set `$ErrorActionPreference = 'Stop'` and define local `Write-*` helpers: `Write-Info`/`Write-Ok`/`Write-Warn`, plus `Write-Err` in the glab and IDEA scripts.
- Idempotency checks before side effects: `command -v <tool>`, directory checks, `dpkg -l`, `winget list`, `scoop bucket list`.
- `|| true` marks steps that are allowed to fail (`ufw allow`, `systemctl … enable`). See the anti-pattern above about units the repo doesn't ship.
- Release helpers: `gitlab_latest_tag` returns 1 on HTTP failure. `github_latest_tag` prints an error and returns 0 with empty output on HTTP failure (`home/.chezmoitemplates/common/script_release_helpers:157-160`), so `TAG=$(github_latest_tag …) || exit 1` doesn't stop there and the caller fails later at download (`unix/run_once_after_529-install-lazygit.sh.tmpl:50-53`). In new callers, test for an empty tag: `[ -n "$TAG" ] || { error "…"; exit 1; }`.
- CI scripts use exit codes 0 (ok), 1 (render/shellcheck/drift/regression failures) and 2 (usage error or D-09 violation) (`ci/render.sh:42`).

## Cross-Cutting Concerns

**Logging:** ANSI-colored `info`/`warn`/`error`/`success` from `home/.chezmoitemplates/common/script_helper`; plain `echo` in Termux scripts; colored `Write-*` in PowerShell. Caddy logs JSON to stdout through `(common)`. systemd user units log to the journal. No structured logging in scripts.

**Validation:** render-time CI (`ci/render.sh gate`, `ci/check-regressions.sh`, `ci/test-release-helpers.sh`, `ci/self-test.sh`, `ci/compose-config.sh`). Local checks: `chezmoi execute-template < file`, `chezmoi data`, `chezmoi diff`, `chezmoi apply --dry-run --verbose`, `bash ci/render.sh one <profile> <file>`. Nothing validates the live VPS or the decrypted secrets.

**Authentication (client credentials in the repo):** credentials are GPG-encrypted files. Single-line keys live in `home/dot_keys/encrypted_<name>-key.txt.asc` and are injected with `include | decrypt | trim`, with the Zup variant chosen by `.settings.workplace`. Environment secrets live in `home/dot_zshrc.d/encrypted_{300,403,404,405}-*.zsh.asc`; `504-zup.zsh.tmpl` only maps variables already defined there. SSH keys live in `home/private_dot_ssh/encrypted_private_*.asc`. Stack secrets are `encrypted_dot_env.asc` files, Synapse key files read by `homeserver.yaml.tmpl`, and OpenKnowledge deploy-key files under `secrets/`. The release helpers send `GITHUB_TOKEN` only as an HTTP header. The GPG binary comes from `lookPath` on Unix and Scoop on Windows (`gpg` on the Itaú workstation) (`home/.chezmoi.yaml.tmpl:205-213`).

---

*Architecture analysis: 2026-12-04*
