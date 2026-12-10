---
last_mapped_commit: ab483ce027207e84d14b08cbf8c1d2e505e6e81c
last_mapped_at: 2026-12-10
---
<!-- refreshed: 2026-12-10 -->
# Architecture

**Analysis Date:** 2026-12-10

## System Overview

```text
┌──────────────────────────────────────────────────────────────────────────────┐
│  CLI entry: chezmoi init --apply fabiosouzadev | chezmoi apply | update      │
│  repo root `.chezmoiroot` = "home"  →  source state lives in `home/`         │
└──────────────────────────────┬───────────────────────────────────────────────┘
                               │ chezmoi init (renders once, persists result)
                               ▼
┌──────────────────────────────────────────────────────────────────────────────┐
│  Machine classifier            `home/.chezmoi.yaml.tmpl`                     │
│  env vars + hostname + OS + shell probes → data.settings / dirs / features / │
│  gpg / pager, plus encryption: gpg, gpg.recipient, edit, diff                │
│  → ~/.config/chezmoi/chezmoi.yaml                                            │
└──────────────────────────────┬───────────────────────────────────────────────┘
                               │ every command: deep merge, config data wins
       ┌───────────────────────┼────────────────────────┬──────────────────────┐
       ▼                       ▼                        ▼                      ▼
┌───────────────┐  ┌────────────────────────┐  ┌──────────────────┐  ┌──────────────────┐
│ Static data   │  │ Selection (deny-list)  │  │ Shared partials  │  │ Externals        │
│ `home/        │  │ `home/.chezmoiignore.  │  │ `home/.chezmoi   │  │ `home/.chezmoi   │
│ .chezmoidata/`│  │  tmpl` (target paths)  │  │ templates/`      │  │ externals/`      │
└───────┬───────┘  └───────────┬────────────┘  └────────┬─────────┘  └────────┬─────────┘
        └──────────────────────┴──────────┬─────────────┴─────────────────────┘
                                          ▼
┌──────────────────────────────────────────────────────────────────────────────┐
│  Apply pipeline (ordered by full target path)                                │
│  1. before scripts  `home/.chezmoiscripts/<dir>/run_{once,onchange}_before_*`│
│  2. files + externals  `home/dot_*`, `home/private_*`, `home/AppData/`       │
│     (decrypt `encrypted_*.asc`, render `*.tmpl`, drop empty renders)         │
│  3. after scripts   `home/.chezmoiscripts/<dir>/run_{once,onchange}_after_*` │
└───────────────┬──────────────────────────────────────┬───────────────────────┘
                ▼                                      ▼
┌───────────────────────────────────┐  ┌──────────────────────────────────────┐
│ Workstation $HOME                 │  │ VPS service plane (settings.vps)     │
│ zsh (`~/.zshrc.d`), ~/.config/*,  │  │ `~/.local/opt/dockge` (auto-started) │
│ AI-tool configs that call the VPS │  │ `~/.local/opt/stacks/<13 stacks>`    │
│ (OmniRoute, Hindsight, OK MCP)    │  │ behind containerized Caddy           │
└───────────────────────────────────┘  └──────────────────┬───────────────────┘
                                                          │ hermes-sync / omniroute-sync
                                                          │ chezmoi add --encrypt → git push
                                                          ▼
                                       ┌──────────────────────────────────────┐
                                       │ Source repo: origin = codeberg.org/  │
                                       │ fabiosouzadev/dotfiles (GPG blobs)   │
                                       └──────────────────────────────────────┘
```

VPS service topology (all stacks under `home/dot_local/opt/stacks/`):

```text
 clients ──HTTPS :443 (hostnames)──┐      ┌──plain HTTP :<port> (public IP)── AI CLIs
                                   ▼      ▼
              ┌──────── caddy (caddy:alpine) `caddy/Caddyfile.tmpl` ────────┐
              │ host ports 80, 443, 443/udp, 3001, 6333, 8008, 8084, 8085,  │
              │ 8642, 9119, 9999, 20128, 20129, 20132                       │
              └──────────────────────────┬──────────────────────────────────┘
                           edge-network (external; no stack creates it)
   ┌────────────┬────────────┬───────────┼───────────┬───────────┬───────────┬────────────┐
   ▼            ▼            ▼           ▼           ▼           ▼           ▼            ▼
 omniroute    hermes      hindsight  openknowledge openwebui   synapse   uptime-kuma  qdrant, ollama
 20128/29/32  8642, 9119  8888, 9999   8080         8080        8008      3001         6333, 11434
   │ redis-network, qdrant-network      │ postgres-network ◄── synapse      ▲
   ▼                                    ▼                                  │ omniroute-network
 redis, qdrant                       postgres (pgvector)                 openwebui
 hermes ── hindsight-network / camofox-network / openknowledge-network ──► hindsight, camofox, openknowledge
 camofox publishes 9377, 6080, 5901 directly (not on edge-network); dockge publishes 5001
```

## Component Responsibilities

| Component | Responsibility | File |
|-----------|----------------|------|
| Source-root pointer | Makes `home/` the chezmoi source state; repo root files are never applied | `.chezmoiroot` |
| Machine classifier | Detects CI/cloud IDE/devcontainer/container/WSL/SSH/TTY/GUI/VPS/Termux/managed host; emits `.settings`, `.dirs`, `.features`, `.gpg`, `.pager`; configures GPG encryption, `nvim` editor, `delta` diff pager | `home/.chezmoi.yaml.tmpl` |
| Static data | Package, font, kernel, WM, AI-tool, repo lists and fixed feature flags | `home/.chezmoidata/**` |
| Selection filter | Target-path deny-list per OS, Termux, VPS, `omarchy` host, `Itau` workplace | `home/.chezmoiignore.tmpl` |
| Guards and helpers | `exit 0` guard partials, `set -euo pipefail` + log helpers, GitHub/GitLab release-tag helpers, mise activation, completion dirs | `home/.chezmoitemplates/{common,linux,darwin,windows,workplace}/` |
| Externals | Upstream themes/plugins/repos (atuin theme, delta theme, polybar/rofi themes, tmux TPM, wallpapers) | `home/.chezmoiexternals/*.toml.tmpl` |
| Provisioning scripts | Imperative installs per platform (50 scripts) | `home/.chezmoiscripts/{linux,unix,darwin,windows,termux,vps}/` |
| Shell layer | `~/.zshrc` loader + numbered modules, encrypted secret modules | `home/dot_zshrc.tmpl`, `home/dot_zshrc.d/` |
| App configs | `~/.config/<app>/` for terminals, WMs, git, mise, tmux, opencode, systemd units | `home/private_dot_config/` |
| AI client configs | Point coding tools at OmniRoute (LLM gateway) and Hindsight (memory); `home/dot_claude-code-router/config.json` is the exception and routes to OpenRouter, local Ollama and Gemini | `home/dot_claude/`, `home/dot_codex/`, `home/dot_qwen/`, `home/dot_hindsight/`, `home/private_dot_config/opencode/`, `home/AppData/Roaming/devin/`, `home/dot_claude-code-router/` |
| Hermes agent state | Hermes config, encrypted `.env`/tokens, skills, Hindsight plugin config, isolated `home/` | `home/dot_hermes/` |
| Key files | Single-value GPG ciphertext files consumed by templates via `include … \| decrypt` | `home/dot_keys/` |
| VPS stacks | Compose definitions, encrypted `.env`, Dockerfiles, init scripts, Synapse data | `home/dot_local/opt/stacks/<name>/` |
| Stack manager | Dockge, the only service a script starts | `home/dot_local/opt/dockge/compose.yaml.tmpl` |
| Edge proxy | TLS termination and hostname/port routing to containers | `home/dot_local/opt/stacks/caddy/compose.yaml.tmpl`, `home/dot_local/opt/stacks/caddy/Caddyfile.tmpl` |
| Reverse-sync CLIs | Export selective VPS runtime state and re-add it to the source as ciphertext | `home/dot_local/bin/executable_hermes-sync`, `home/dot_local/bin/executable_omniroute-sync` |
| Host-mode units | `systemd --user` units for a source-built OmniRoute and the Hermes dashboard | `home/private_dot_config/private_systemd/private_user/` |
| Git identity | Context-selected identity via `[include]` | `home/private_dot_config/git/config.tmpl`, `home/private_dot_config/git/config.*.inc.tmpl` |

## Pattern Overview

**Overall:** Declarative desired state (chezmoi source state) with init-time machine classification, two-stage selection (ignore deny-list + render-time `exit 0` guards), data-driven imperative provisioning hooks, and a file-delivered Docker Compose service plane on the VPS whose state is backed up back into the same repo as GPG ciphertext.

**Key Characteristics:**
- One source tree serves every machine. Differences live in data, template conditionals and ignore rules; there are no per-machine branches.
- Behavior keys off `.settings.osid` (54 uses), `.settings.workplace` (20), `.settings.vps` (19), `.chezmoi.os` (29) and `.settings.ephemeral`/`headless`/`termux`. `.settings.profile` is a derived label read in one place (`home/.chezmoiscripts/unix/run_onchange_after_605-clone-my-repos.sh.tmpl:116`).
- Lists live in `home/.chezmoidata/`; scripts and file templates iterate them with `range`, so a data edit changes the rendered script and re-triggers it.
- Secrets are GPG ciphertext in git (44 `encrypted_*.asc` files), decrypted by chezmoi at apply time; no password-manager template functions are used.
- VPS services are delivered as files; only Dockge is started by a script. Every other stack is started from Dockge or `docker compose up -d`.
- No CI workflow or test harness exists in the working tree (see Architectural Constraints).

## Layers

**Machine classification (init-time):**
- Purpose: Turn the current machine into a fixed fact set.
- Location: `home/.chezmoi.yaml.tmpl`
- Contains: env-var probes (`:17-36`), hostname handling (`:39-47`), managed-host match (`:55-60`), WSL/container/SSH/TTY/GUI probes (`:63-110`), VPS detection (`:113-127`), Termux (`:130`), derived `ephemeral`/`headless`/`interactive` (`:133-139`), `osid` (`:143-146`), hardware hints (`:149-151`), `dirs` (`:155-167`), `features` (`:171-195`), `gpg.program` (`:205-213`), `pager` (`:216-221`), TTY debug print (`:229-247`), emitted `data` (`:250-284`), chezmoi settings (`:287-299`).
- Depends on: chezmoi built-ins (`.chezmoi.os`, `.chezmoi.osRelease`, `.chezmoi.hostname`, `.chezmoi.kernel`), `env`, `output`, `lookPath`, `stdinIsATTY`.
- Used by: every template, `home/.chezmoiignore.tmpl`, every guard.

**Static data:**
- Purpose: Version-controlled lists and fixed flags, read on every chezmoi command.
- Location: `home/.chezmoidata/` (`ai_tools.yaml`, `idea.yaml`, `ollama.yaml`, `omniroute.yaml`, `repos.json`, `darwin/`, `linux/`, `linux/packages/`, `termux/`, `vps/`, `windows/`)
- Contains: `packages.*`, `fonts.*`, `linux.*.kernels`, `ai_tools.*`, `repos.*`, `termux.*`, `omniroute.*`, and `features.*` fragments.
- Depends on: nothing (plain YAML/JSON/TOML; cannot be templates).
- Used by: provisioning scripts, `home/private_dot_config/homebrew/*.tmpl`, `home/dot_zshrc.d/311-ollama.zsh.tmpl`, `home/dot_zshrc.d/termux.zsh.tmpl`.

**Selection:**
- Purpose: Decide which target paths exist on this machine (coarse) and whether a rendered script does anything (fine).
- Location: `home/.chezmoiignore.tmpl`; guards in `home/.chezmoitemplates/{common,linux,darwin,windows,workplace}/`
- Contains: per-OS blocks (`.chezmoiignore.tmpl:4-30`), Termux (`:34-37`), VPS (`:41-80`), non-VPS (`:82-86`), `omarchy` host (`:90-135`), `Itau` workplace (`:138-185`); guards that render `exit 0`.
- Depends on: `.settings.*`, `.chezmoi.os`.
- Used by: chezmoi source-state reader; every script that includes a guard.

**Provisioning (imperative hooks):**
- Purpose: Install packages, toolchains, drivers and host services that files alone cannot express.
- Location: `home/.chezmoiscripts/linux/` (24), `unix/` (10), `darwin/` (5), `vps/` (4), `windows/` (4, PowerShell), `termux/` (3)
- Contains: `run_once_before_*` (17), `run_onchange_before_*` (4), `run_once_after_*` (24), `run_onchange_after_*` (5).
- Depends on: data layer, guards, `common/script_helper`, `common/script_release_helpers`, network access, `sudo` on unmanaged hosts.
- Used by: `chezmoi apply`.

**Declarative files:**
- Purpose: Everything that lands in `~`.
- Location: `home/dot_*`, `home/private_*`, `home/AppData/`
- Contains: shell, app configs, AI-tool configs, SSH material, Hermes state, key files, VPS stack files, sync CLIs.
- Depends on: data layer (`.tmpl` files), GPG (`encrypted_*` files and `include … | decrypt` calls).
- Used by: the user's tools at runtime; the VPS stacks.

**Externals:**
- Purpose: Pull upstream artifacts into `~/.config` without vendoring them.
- Location: `home/.chezmoiexternals/` (`atuin`, `git`, `i3`, `tmux`, `wallpapers` active; `firefox`, `icons` fully commented)
- Contains: `archive`, `file` and `git-repo` entries, `refreshPeriod = "168h"`; Linux-only and GUI-only conditions inside `i3.toml.tmpl:1`, `icons.toml.tmpl:1`, `wallpapers.toml.tmpl:1`.
- Depends on: network; `.settings` for conditions.
- Used by: `linux/run_onchange_after_506-install-fonts.sh.tmpl:47-62` (copies fonts shipped by the polybar/rofi externals).

**VPS service plane:**
- Purpose: Self-hosted AI gateway, agent, memory, knowledge base, chat, Matrix and monitoring.
- Location: `home/dot_local/opt/stacks/{caddy,camofox,hermes,hindsight,ollama,omniroute,openknowledge,openwebui,postgres,qdrant,redis,synapse,uptime-kuma}/`, `home/dot_local/opt/dockge/`
- Contains: one `compose.yaml.tmpl` per stack (templating limited to `.chezmoi.homeDir`/`uid`/`gid`), `encrypted_dot_env.asc` in 7 stacks, `Dockerfile` in `omniroute/` and `openknowledge/`, `postgres/init-databases.sh`, `synapse/data/`.
- Depends on: Docker Engine + compose plugin and a manually created `edge-network` on the VPS host.
- Used by: workstation AI-tool configs, Termux helpers, Hermes.

**Client integration:**
- Purpose: Wire workstation coding tools to the VPS gateway (OmniRoute) and/or the memory service (Hindsight).
- Location: `home/dot_claude/settings.json.tmpl`, `home/dot_codex/{auth.json.tmpl,private_config.toml.tmpl,omniroute.config.toml.tmpl}`, `home/dot_qwen/settings.json.tmpl`, `home/dot_hindsight/coding-agent.json.tmpl`, `home/private_dot_config/opencode/opencode.json.tmpl`, `home/AppData/Roaming/devin/mcp_config.json.tmpl`, `home/dot_zshrc.d/604-openclaude.zsh.tmpl`, `home/dot_zshrc.d/605-omniroute.zsh.tmpl`
- Contains: OmniRoute base URLs/keys (Claude Code, Codex, OpenCode, OpenClaude, Devin MCP); Hindsight hooks, plugin or local MCP entries (Claude Code, Codex, OpenCode, Qwen Code) backed by `~/.hindsight/coding-agent.json`, and a direct HTTPS MCP entry for Devin (`home/AppData/Roaming/devin/mcp_config.json.tmpl:19-26`); Qwen Code keeps its own `qwen-oauth` login (`home/dot_qwen/settings.json.tmpl:4`).
- Depends on: `home/dot_keys/encrypted_*.txt.asc`, VPS stacks being up.
- Used by: Claude Code, Codex, OpenCode, Qwen Code, OpenClaude, Devin, Hindsight coding-agent hooks.

**Reverse sync:**
- Purpose: Persist small, stable VPS runtime state (configs, `.env`, SQL exports, manifests) back into git.
- Location: `home/dot_local/bin/executable_hermes-sync`, `home/dot_local/bin/executable_omniroute-sync`
- Contains: `export | push | pull | status | doctor` (+ `fix-permissions` for OmniRoute).
- Depends on: `chezmoi add --encrypt`, `python3`, `sqlite3`, `docker`, `setfacl`.
- Used by: the operator on the VPS; alias `hermes-sync-push` (`home/dot_zshrc.d/606-hermes.zsh.tmpl:27`) also runs `git add/commit/push` in the source dir.

## Data Flow

### Primary Request Path: `chezmoi init` → `chezmoi apply`

1. Bootstrap clones the repo into `~/.local/share/chezmoi` (`README.md:20`, `README.md:26-27`, `README.md:33-34`). The `fabiosouzadev` shorthand resolves to chezmoi's GitHub default (`github.com/fabiosouzadev/dotfiles`); this checkout's `origin` is `https://codeberg.org/fabiosouzadev/dotfiles.git`.
2. chezmoi reads `.chezmoiroot:1` and treats `home/` as the source state.
3. `chezmoi init` renders `home/.chezmoi.yaml.tmpl` once and writes `~/.config/chezmoi/chezmoi.yaml` containing `data:` (`:283-284`) and `encryption: gpg` / `gpg.recipient` / `gpg.args` / `diff` / `edit` (`:287-299`). Shell probes run here (`:45`, `:74-77`, `:96`) and on macOS `scutil` (`:43`).
4. On every command chezmoi loads all of `home/.chezmoidata/**` and deep-merges it with the config `data`; config keys win on conflicts.
5. `home/.chezmoiignore.tmpl` renders against `.settings` and removes target paths (`:4-185`).
6. `home/.chezmoiexternals/*.toml.tmpl` render; due externals are fetched into `~/.config/...`.
7. `run_*_before_*` scripts render and execute in target-path order (e.g. `.chezmoiscripts/linux/100-…` before `.chezmoiscripts/linux/224-…`). Guards render `exit 0` when they do not apply (`home/.chezmoitemplates/linux/script_linux_only:1-3`).
8. Files, directories and externals are written to `~`: attributes are stripped (`dot_`, `private_`, `executable_`, `readonly_`, `empty_`, `literal_`), `encrypted_*.asc` is decrypted with GPG, `*.tmpl` is rendered (inline secrets via `include … | decrypt`), templates that render empty produce no file.
9. `run_*_after_*` scripts execute in target-path order; on the VPS this ends with `.chezmoiscripts/vps/505…532`.
10. chezmoi records the content hash of each `run_once_`/`run_onchange_` script in its persistent state; reset with `chezmoi state delete-bucket --bucket=scriptState` (`README.md:217`). `chezmoi update` = `git pull` + apply (`README.md:40`).

### Machine and Profile Selection

1. Profile starts as `env CHEZMOI_PROFILE` or `personal` (`home/.chezmoi.yaml.tmpl:50-53`).
2. A hostname match on two known corporate hosts sets `ismanaged`, `profile = "work"` and `workplace` to `Zup` or `Itau` (`:55-60`). Managed hosts get `features.sudo.enabled = false`, `features.systemd.enabled = false`, `features.runtime.background_services = false` (`:171-183`).
3. On Linux, VPS detection (`CHEZMOI_VPS`, hostname containing `vps`/`vnic`, hostname prefix `instance-`, or Ubuntu + user `ubuntu` + SSH + no GUI) sets `settings.vps` and `profile = "vps"` (`:113-127`). Later assignments win, so detection overrides `CHEZMOI_PROFILE`.
4. Termux is `TERMUX_VERSION` only (`:130`). `osid` is `linux-<distro id>` on Linux and the bare `.chezmoi.os` elsewhere (`:143-146`); Termux builds report Go's `android`, so `linux/` scripts drop out on Termux through the `osid` check.
5. `home/.chezmoiignore.tmpl` applies the deny-lists; guards and inline `{{ if .settings.vps }}` / `features.*` checks inside each script make the final call.

Effective script directories per machine class:

| Machine class | Key settings | Script dirs applied | Notes |
|---------------|--------------|---------------------|-------|
| EndeavourOS / CachyOS desktop | `osid` contains `endeavouros`/`cachyos` | `linux/`, `unix/` | `linux/script_arch_based_only` passes; `linux/199` (paru) only on EndeavourOS |
| Ubuntu desktop | `osid = linux-ubuntu` | `linux/`, `unix/` | `linux/script_ubuntu_only` paths, PPAs/sources/debs in `linux/202` |
| Zup laptop (WSL Ubuntu) | `workplace = Zup`, `ismanaged`, `wsl` | `linux/`, `unix/` | `workplace/script_is_not_zup` skips `linux/102,201,202,205,207,216,224` and `unix/556`; `linux/223` installs release tarballs into `~/.local`; `unix/528` (glab) is Zup-only |
| Itau workstation (Windows) | `workplace = Itau`, `osid = windows` | none | `.chezmoiscripts/**` and most targets ignored (`home/.chezmoiignore.tmpl:138-185`) |
| Personal Windows | `osid = windows` | `windows/` | `unix/`, zsh files ignored (`:25-30`) |
| macOS | `osid = darwin` | `darwin/`, `unix/` | MacPorts + Homebrew |
| Termux (Android) | `settings.termux` | `termux/`, `unix/` | `termux/` scripts carry no guards; they rely on `:34-37` |
| Oracle VPS | `settings.vps` | `linux/`, `unix/`, `vps/` | VPS-aware branches in `linux/102,202,207,216,223,224,504,505,506,533`; `unix/590` skips; `linux/205` still runs |
| `omarchy` host | hostname contains `omarchy` | none | near-total deny-list (`:90-135`) |

### Render-time Secret Injection

1. A template builds the ciphertext path from the source dir: `joinPath .chezmoi.sourceDir "dot_keys" "encrypted_omniroute-key.txt.asc"` (`home/dot_claude/settings.json.tmpl:1`).
2. Context overrides swap the file (`home/dot_claude/settings.json.tmpl:2-4` selects `encrypted_omniroute-key-zup.txt.asc` when `workplace = Zup`).
3. `{{ include $path | decrypt | trim }}` decrypts with GPG and inlines the value into the rendered target (`home/dot_claude/settings.json.tmpl:8`).
4. The same key files are also deployed as targets under `~/.keys/` because `home/dot_keys/` is not ignored anywhere.

### Shell Startup

1. `~/.zshrc` (`home/dot_zshrc.tmpl:4-10`) sets `ZDOTDIR=$HOME` and sources `~/.zshrc.d/*.zsh` in glob order.
2. Numbered modules load in order: `099-zshenv` (PATH from `.dirs.bin`), zinit, history, fzf, keybindings, aliases, decrypted `300-ai-api-keys`, AI integrations (`302`, `311`, `312`), decrypted `403`/`404`/`405`, `504-zup`, `604`/`605`/`606`, `999-autoload-compinit`, then `termux.zsh` (letters sort after digits).
3. Encrypted 4xx modules export raw variables; later plaintext modules re-export them under tool names (`home/dot_zshrc.d/504-zup.zsh.tmpl:58-62` maps `ZUP_*` variables). Keep producers numbered before consumers.
4. Conditional modules wrap their whole body in `{{ if }}` and render empty (no file) or comment-only where the condition fails (`home/dot_zshrc.d/termux.zsh.tmpl:1,165`, `home/dot_zshrc.d/504-zup.zsh.tmpl:1,64`).

### VPS Deployment Path

1. `settings.vps` keeps `.chezmoiscripts/vps/**`, `.local/bin/hermes-sync` and `.local/bin/omniroute-sync` (`home/.chezmoiignore.tmpl:82-86`).
2. The files phase writes `~/.local/opt/dockge/compose.yaml` and `~/.local/opt/stacks/<stack>/` with decrypted `.env`, keys and `homeserver.yaml`.
3. `vps/run_once_after_505-install-dockge.sh.tmpl:14-21` runs `docker compose up -d` in `~/.local/opt/dockge` (Dockge on host port 5001, stacks dir mounted at the same path, `home/dot_local/opt/dockge/compose.yaml.tmpl:6-8,21,27`).
4. `vps/run_once_after_530-install-caddy.sh.tmpl:13-28` installs host Caddy from apt and opens UFW 80/443; `vps/531` installs agentmemory with npm and enables `agentmemory.service`; `vps/532` installs `camofox-browser` into `~/camofox` and enables `camofox.service`.
5. The operator starts stacks from Dockge or `docker compose up -d`. Networks impose the order: create `edge-network` by hand; start `postgres` (creates `postgres-network`), `redis` (`redis-network`), `qdrant` (`qdrant-network`) first; then `omniroute` (`omniroute-network`), `hindsight` (`hindsight-network`), `camofox` (`camofox-network`), `openknowledge` (`openknowledge-network`), `synapse`; then `hermes` and `openwebui`; `caddy` needs only `edge-network`.

### VPS Request Path

1. HTTPS requests hit the Caddy container (`home/dot_local/opt/stacks/caddy/compose.yaml.tmpl:31-57`), matched by hostname in `home/dot_local/opt/stacks/caddy/Caddyfile.tmpl:17-97` (`(common)` snippet adds compression, security headers, JSON stdout logs, `:1-15`).
2. Caddy proxies over `edge-network` by container name (e.g. `hindsight:8888` for `/v1/*` and `/mcp/*`, `hindsight:9999` otherwise, `Caddyfile.tmpl:59-73`).
3. Services call each other by container name: Hermes → `omniroute:20129/v1` (`home/dot_local/opt/stacks/hermes/compose.yaml.tmpl:20`), Hindsight → `omniroute:20129/v1` and `postgres:5432` (`home/dot_local/opt/stacks/hindsight/compose.yaml.tmpl:36,57`), OmniRoute → `redis:6379`, `qdrant:6333` (`home/dot_local/opt/stacks/omniroute/compose.yaml.tmpl:38-50`), Synapse → `postgres` (`home/dot_local/opt/stacks/synapse/data/homeserver.yaml.tmpl:37-46`).
4. Each `http://:<port>` Caddy site also serves plain HTTP on a published host port; the AI CLI configs use this path with a hard-coded IP (`home/dot_codex/private_config.toml.tmpl:13`).

### Reverse Sync (VPS → repo)

1. `hermes-sync push` exports `~/.hermes/sync/{manifest.json,kanban-config.sql,skills-manifest.tsv}` then runs `chezmoi add --encrypt --force` on `.env`, `auth.json`, `gmail_app_password.txt`, `memories/USER.md`, `memories/MEMORY.md` (`home/dot_local/bin/executable_hermes-sync:34-40,229-243,305-310`).
2. `omniroute-sync push` snapshots `storage.sqlite` with the SQLite backup API, exports semantic tables to `restore/config.sql`, writes a manifest, then `chezmoi add --encrypt` (`home/dot_local/bin/executable_omniroute-sync:131-136,633-823,1037-1052,1616-1648`). Ciphertext lands in `home/dot_local/opt/stacks/omniroute/restore/`.
3. The operator commits and pushes; `pull` restores the SQL (OmniRoute stops the container, backs up the DB, imports, restarts and waits for health).

**State Management:**
- Machine facts: `~/.config/chezmoi/chezmoi.yaml`, fixed at `chezmoi init`; chezmoi warns when `home/.chezmoi.yaml.tmpl` changes and `chezmoi init` must re-run.
- Script history: chezmoi persistent state (`scriptState` bucket), keyed by rendered-content hash.
- Desired state: git under `home/`; secrets as GPG ciphertext.
- Service runtime: Docker named volumes (`postgres_data`, `qdrant_data`, `redis-data`, `ollama_data`, `openwebui_data`, `openknowledge-data`, `caddy_data`, `caddy_config`) and bind mounts (`~/.hermes` → `/opt/data`, `~/.local/opt/stacks/omniroute/data` → `/app/data`, `~/.local/share/apps/dockge`, `~/.camofox/{profiles,cookies,traces}`, `synapse/data`). Only the sync-tool selections flow back into git.

## Key Abstractions

**Environment fact set (`.settings`):**
- Purpose: Booleans/strings describing the machine (`vps`, `ephemeral`, `headless`, `interactive`, `ci`, `wsl`, `termux`, `inContainer`, `ssh`, `tty`, `guiAvailable`, `osid`, `hostname`, `ismanaged`, `profile`, `workplace`, `username`, hardware hints).
- Examples: `home/.chezmoi.yaml.tmpl:250-276`
- Pattern: Init-time classification dict; read everywhere, never written by templates.

**Feature flags (`.features`):**
- Purpose: Switches combined from the classifier and data files.
- Examples: classifier keys `sudo`, `systemd`, `runtime`, `kernels`, `rtl8821ce`, `i3`, `niri`, `ollama.{install,mode}` (`home/.chezmoi.yaml.tmpl:180-195`); data keys `features.ai.*` (`home/.chezmoidata/ai_tools.yaml:1-7`), `features.ollama.*` (`home/.chezmoidata/ollama.yaml`), `features.idea.*` (`home/.chezmoidata/idea.yaml`), `features.repos.*` (`home/.chezmoidata/repos.json:2-8`), `features.{dockge,tailscale,hermes.*}` (`home/.chezmoidata/vps/features.yaml`).
- Pattern: Deep-merged namespace; classifier wins on key collisions. Data-file flags apply to every machine regardless of the data file's directory.

**Guard partial:**
- Purpose: Make a rendered script a no-op where it does not apply.
- Examples: `home/.chezmoitemplates/common/script_is_not_ephemeral`, `common/script_is_not_headless`, `linux/script_linux_only`, `linux/script_arch_based_only`, `linux/script_ubuntu_only`, `darwin/script_darwin_only`, `windows/script_windows_only`, `workplace/script_is_vps`, `workplace/script_is_not_vps`, `workplace/script_is_zup`, `workplace/script_is_not_zup`, `workplace/script_is_instivo`
- Pattern: `{{ if <condition fails> }}exit 0{{ end }}` included near the top with `{{ template "<dir>/<name>" . }}`; valid in bash and PowerShell. Two alternates exist: wrap the body in `{{ if <flag> }}…{{ end }}` (`home/.chezmoiscripts/linux/run_once_before_100-install-linux-kernels.sh.tmpl:5,43`) or wrap the whole file including the shebang so it renders empty and chezmoi skips it (`home/.chezmoiscripts/unix/run_once_after_524-install-cursor-cli.sh.tmpl:1,18`).

**Data-driven installer:**
- Purpose: Keep "what to install" in data and "how" in one loop.
- Examples: `home/.chezmoidata/ai_tools.yaml` + `home/.chezmoiscripts/unix/run_once_after_590-install-ai-tools.sh.tmpl:14-72`; `home/.chezmoidata/linux/packages/archlinux.yaml` + `home/.chezmoiscripts/linux/run_onchange_before_201-install-arch-packages.sh.tmpl:18-24`; `home/.chezmoidata/linux/packages/ubuntu.json` + `home/.chezmoiscripts/linux/run_onchange_before_202-install-ubuntu-packages.sh.tmpl`; `home/.chezmoidata/windows/packages.yaml` + `home/.chezmoiscripts/windows/run_onchange_before_201-install-winget-packages.ps1.tmpl`
- Pattern: `range` over a data list; per-entry `feature_flag` resolved against `features.ai.*`, optional `block_on_workplace`, `env`, `completions_cmd`; `run_onchange_` or content-hash `run_once_` makes edits re-run.

**Encrypted key file:**
- Purpose: One secret value reusable by many templates.
- Examples: `home/dot_keys/encrypted_omniroute-key.txt.asc`, `encrypted_omniroute-key-zup.txt.asc`, `encrypted_hindsight-key.txt.asc`, `encrypted_wakatime-key.txt.asc`, `encrypted_bulk-metadata-edit-key.txt.asc`; Synapse-local equivalents in `home/dot_local/opt/stacks/synapse/encrypted_*-key.txt.asc`.
- Pattern: `{{ include (joinPath .chezmoi.sourceDir …) | decrypt | trim }}`.

**Stack directory:**
- Purpose: One self-contained Compose project per service.
- Examples: `home/dot_local/opt/stacks/hindsight/{compose.yaml.tmpl,encrypted_dot_env.asc}`, `home/dot_local/opt/stacks/openknowledge/{compose.yaml.tmpl,Dockerfile,entrypoint.sh,secrets/}`
- Pattern: `container_name` = service DNS name; `expose` internally, Caddy publishes; dedicated network created by the owning stack (`name: <svc>-network`), consumers declare it `external: true`; secrets come from the decrypted `.env` (`env_file` and `${VAR}` interpolation) or Compose `secrets:`.

**Zsh module:**
- Purpose: One concern per file under `~/.zshrc.d/`.
- Examples: `home/dot_zshrc.d/099-zshenv.zsh.tmpl`, `home/dot_zshrc.d/311-ollama.zsh.tmpl`, `home/dot_zshrc.d/encrypted_300-ai-api-keys.zsh.asc`
- Pattern: `NNN-name.zsh.tmpl`; number = load order; secrets in `encrypted_NNN-name.zsh.asc`.

**Context include (git identity):**
- Purpose: Select identity/signing key/SSH command per context.
- Examples: `home/private_dot_config/git/config.tmpl:48-66` choosing `config.zup.inc`, `config.itau.inc`, `config.vps.inc` or `config.personal.inc`; `includeIf "gitdir:…"` for personal workspaces on Zup (`:51-56`).
- Pattern: base config + `[include]` chosen by `.settings.workplace` / `.settings.vps`.

**Sync CLI:**
- Purpose: Selective, encrypted backup of service state.
- Examples: `home/dot_local/bin/executable_hermes-sync`, `home/dot_local/bin/executable_omniroute-sync`
- Pattern: Bash dispatcher (`case "${1:-}"`) with embedded Python for SQLite export; `chezmoi add --encrypt`; prints the git commands to run.

## Entry Points

**Bootstrap:**
- Location: `README.md:17-35`
- Triggers: New machine.
- Responsibilities: Install chezmoi, clone, `init --apply`.

**Config template:**
- Location: `home/.chezmoi.yaml.tmpl`
- Triggers: `chezmoi init` (and re-init after the template changes).
- Responsibilities: Classify the machine; write chezmoi config and data.

**Apply/update:**
- Location: `home/` (whole source state)
- Triggers: `chezmoi apply`, `chezmoi update`, alias `vps-update` (`home/dot_zshrc.d/termux.zsh.tmpl:32`).
- Responsibilities: Filter, run scripts, write files, fetch externals.

**Interactive shell:**
- Location: `home/dot_zshrc.tmpl`, `home/dot_zshrc.d/`
- Triggers: Every zsh start (bash uses the standalone `home/dot_bashrc`).
- Responsibilities: Environment, plugins, aliases, secret exports.

**Stack manager:**
- Location: `home/dot_local/opt/dockge/compose.yaml.tmpl`
- Triggers: `vps/run_once_after_505-install-dockge.sh.tmpl`; Dockge UI on host port 5001.
- Responsibilities: Start/stop stacks in `~/.local/opt/stacks`.

**Edge proxy:**
- Location: `home/dot_local/opt/stacks/caddy/Caddyfile.tmpl`
- Triggers: Inbound HTTP(S) on the VPS.
- Responsibilities: TLS, hostname routing, per-port plain-HTTP routing.

**Sync CLIs:**
- Location: `home/dot_local/bin/executable_hermes-sync`, `home/dot_local/bin/executable_omniroute-sync`
- Triggers: Operator on the VPS (`hermes-sync-push`, `hermes-sync-pull` aliases in `home/dot_zshrc.d/606-hermes.zsh.tmpl:27-30`).
- Responsibilities: Export, encrypt-add, restore, doctor.

**Host-mode units:**
- Location: `home/private_dot_config/private_systemd/private_user/omniroute.service.tmpl`, `hermes-dashboard.service.tmpl`
- Triggers: Manual `systemctl --user enable --now …` (no script enables them).
- Responsibilities: Run OmniRoute from `~/.local/src/OmniRoute` and the Hermes dashboard on port 9119.

## Architectural Constraints

- **Threading:** chezmoi applies sequentially; scripts run one at a time, no parallel hooks. Containers run concurrently and are managed outside chezmoi.
- **Global state:** `~/.config/chezmoi/chezmoi.yaml` (init-time facts), chezmoi persistent state (script hashes), the single merged data namespace, Docker external networks, and host ports on the VPS.
- **Circular imports:** None. Partial ordering inside scripts: `common/script_release_helpers` must follow `common/script_helper` (uses `info`/`error`, stated at `home/.chezmoitemplates/common/script_release_helpers:10-11`); `workplace/script_is_vps` and `workplace/script_is_not_vps` call `info` and must follow `common/script_helper`.
- **Script order across directories:** chezmoi sorts scripts by full target path (`.chezmoiscripts/<dir>/<NNN-name>`), so the directory name dominates: after-scripts run `darwin/` → `linux/` → `termux/` → `unix/` → `vps/` → `windows/`. Numeric ranges (`README.md:137-144`) order scripts only within one directory; `linux/504` runs before `unix/503`.
- **Init-time facts:** Hostname, WSL, VPS, GUI, `gpg.program`, `dirs` are frozen in the generated config. Adding or changing a key in `home/.chezmoi.yaml.tmpl` requires `chezmoi init` on every machine (`home/.chezmoitemplates/linux/script_arch_based_only:13-16`).
- **Data is global:** chezmoi loads every file under `home/.chezmoidata/` on every machine; `.chezmoiignore` entries for `.chezmoidata/...` (`home/.chezmoiignore.tmpl:6,14,21,36,50,140`) have no effect (verified with chezmoi v2.73.3). Files merge in lexical path order: maps merge recursively, lists are replaced, later files win. `home/.chezmoidata/linux/packages/ubuntu.json` therefore overrides the `ppas`/`sources`/`debs` lists in `ubuntu-gui.json`.
- **Ignore matches target names:** Entries must use the stripped target name (`.chezmoiscripts/linux/216-install-wm.sh`), not the source name; directory globs (`.chezmoiscripts/vps/**`) work.
- **Undefined keys abort the render:** chezmoi's default `missingkey=error` applies; optional keys need `hasKey`, `index` or `default` (`home/.chezmoiscripts/unix/run_once_after_590-install-ai-tools.sh.tmpl:21,25`, `home/.chezmoiscripts/linux/run_onchange_before_202-install-ubuntu-packages.sh.tmpl:22-23`).
- **Script environment:** Scripts inherit the invoking shell's `PATH`. Only `unix/590` activates mise shims (`home/.chezmoitemplates/common/script_eval_mise`); `vps/531` and `vps/532` call `npm` directly.
- **Shell probes:** `CHEZMOI_SKIP_SHELL_PROBES` skips only the WSL GUI probe (`home/.chezmoi.yaml.tmpl:92-97`); the cgroup and `/.dockerenv` probes always run on Linux (`:74-77`).
- **Container heuristic on the VPS:** username `ubuntu` counts as a likely container user (`home/.chezmoi.yaml.tmpl:79`), so `inContainer` and `headless` are true on the VPS.
- **VPS prerequisites:** No script installs Docker Engine on Ubuntu (Docker packages exist only in the Arch `devops` list, `home/.chezmoidata/linux/packages/archlinux.yaml:70-87`); no stack creates `edge-network`.
- **Port ownership on the VPS:** Caddy publishes 80/443 and every per-service port (`home/dot_local/opt/stacks/caddy/compose.yaml.tmpl:37-51`). `uptime-kuma` also publishes 3001 (`home/dot_local/opt/stacks/uptime-kuma/compose.yaml.tmpl:9-10`); host Caddy from `vps/530` targets 80/443 as well; the `hermes-dashboard.service` unit binds 9119.
- **Stack files reach every host:** Only the `omarchy` and `Itau` deny-lists exclude `.local/**`, so `~/.local/opt/stacks/**` (with decrypted `.env` and keys) renders on every other machine, not only on the VPS.
- **Line endings:** `.gitattributes:2` forces LF for all text files; scripts and templates must stay LF on Windows checkouts.
- **No CI in the tree:** `.forgejo/` and `ci/` are absent; `README.md:218-221`, `docs/estrutura.md:16-17` and `docs/convencoes-e-testes.md:169-263` reference them. The last harness version is reachable with `git show ab483ce^:ci/render.sh`.
- **No version pin:** There is no `home/.chezmoiversion`.

## Anti-Patterns

### Per-script ignore entries written with source names

**What happens:** The VPS block lists scripts as `.chezmoiscripts/linux/run_once_before_216-install-wm.sh.tmpl` and similar (`home/.chezmoiignore.tmpl:44-73`).
**Why it's wrong:** chezmoi matches ignore patterns against target names (`.chezmoiscripts/linux/216-install-wm.sh`), so these lines never match. Exclusion depends entirely on in-script guards; `linux/run_once_before_205-configure-keyboard-xorg.sh.tmpl` has no VPS check and still runs on the VPS.
**Do this instead:** Write target names (`.chezmoiscripts/linux/205-configure-keyboard-xorg.sh`) or directory globs, and keep an in-script guard such as `home/.chezmoiscripts/linux/run_once_before_216-install-wm.sh.tmpl:10-13`.

### Treating `.chezmoidata/<platform>/` as platform-scoped

**What happens:** `home/.chezmoidata/vps/features.yaml` sets `features.tailscale.enabled`, `features.dockge.install` and `features.hermes.*` to `true`, and consumers read them without a VPS check (`home/.chezmoiscripts/unix/run_once_after_556-configure-tailscale.sh.tmpl:10`).
**Why it's wrong:** Data files are global, so `unix/556` installs Tailscale on every non-Zup Linux host (and runs its status check on macOS and Termux), and `unix/590` installs Composio on non-VPS hosts while `312-source-composio` only puts it on `PATH` on the VPS.
**Do this instead:** Namespace keys by platform (as `packages.linux.arch.*` in `home/.chezmoidata/linux/packages/archlinux.yaml`) and combine flags with `.settings.vps` at the consumer, as `home/dot_zshrc.d/312-source-composio.zsh.tmpl:1` does.

### Machine-specific absolute paths in shared templates

**What happens:** `/home/fabio.souza/…` is hard-coded in `home/dot_claude/settings.json.tmpl:36-220`, `home/dot_codex/private_config.toml.tmpl:23-58`, `home/dot_qwen/settings.json.tmpl:20-194`, `home/private_dot_config/opencode/opencode.json.tmpl:11`; `/home/ubuntu/…` in `home/dot_local/opt/dockge/compose.yaml.tmpl:24` and `home/dot_local/opt/stacks/uptime-kuma/compose.yaml.tmpl:7`; a `C:\Users\…` path in `home/AppData/Roaming/devin/mcp_config.json.tmpl:9`.
**Why it's wrong:** Hooks, plugins and mounts break on every machine whose home differs.
**Do this instead:** Use `{{ .chezmoi.homeDir }}` or `.dirs.*` (`home/dot_local/opt/stacks/hermes/compose.yaml.tmpl:13-16`, `home/.chezmoi.yaml.tmpl:155-167`).

### Hard-coded VPS address over plain HTTP

**What happens:** The VPS public IPv4 literal on port 20129 is the OmniRoute base URL in `home/dot_claude/settings.json.tmpl:7`, `home/dot_codex/private_config.toml.tmpl:13`, `home/private_dot_config/opencode/opencode.json.tmpl:19`, `home/dot_zshrc.d/604-openclaude.zsh.tmpl:116`, and in `LIVE_WS_ALLOWED_HOSTS` (`home/dot_local/opt/stacks/omniroute/compose.yaml.tmpl:27`).
**Why it's wrong:** Bearer keys travel unencrypted through Caddy's `http://:20129` site, and an IP change requires editing five files.
**Do this instead:** Use the Caddy HTTPS hostname as `home/AppData/Roaming/devin/mcp_config.json.tmpl:20,28` and `home/dot_hindsight/coding-agent.json.tmpl:4` do, ideally from one data key in `home/.chezmoidata/`.

### `run_onchange_` script that does not embed its inputs

**What happens:** `home/.chezmoiscripts/darwin/run_onchange_after_502-install-darwin-packages-homebrew.sh.tmpl` runs `brew bundle` on `~/.config/homebrew/Brewfile`/`Caskfile` but its rendered body contains no package data.
**Why it's wrong:** Editing `home/.chezmoidata/darwin/packages.toml` changes the Brewfile but not the script hash, so the script never re-runs.
**Do this instead:** Embed a hash of the inputs, as `home/.chezmoiscripts/windows/run_onchange_before_201-install-winget-packages.ps1.tmpl:4` does (`# Hash: {{ .packages.windows.winget | toJson | sha256sum }}`).

### Referencing source-state names outside the source tree

**What happens:** `home/.chezmoiscripts/termux/run_once_after_100-termux-ssh-setup.sh.tmpl:11` and `home/.chezmoidata/termux/data.yaml:30` expect `~/.ssh/private_readonly_ssh-key-oracle-dev-2.key`, but the target name is `~/.ssh/ssh-key-oracle-dev-2.key`. The sync doctors check `home/private_dot_hermes/…` and `home/private_dot_omniroute/…` (`home/dot_local/bin/executable_hermes-sync:43-53,257`, `home/dot_local/bin/executable_omniroute-sync:142-152,1082,1089`), which do not exist (the sources are `home/dot_hermes/` and `home/dot_local/opt/stacks/omniroute/`).
**Why it's wrong:** The Termux setup always takes the "key not found" branch and both doctors always pass.
**Do this instead:** Use target paths at runtime and resolve source paths with `chezmoi source-path <target>`.

### Enabling units the repo does not ship

**What happens:** `vps/run_once_after_531-install-agentmemory.sh.tmpl:27` and `vps/run_once_after_532-install-camofox.sh.tmpl:37` run `systemctl --user enable --now` for `agentmemory.service` and `camofox.service` (errors swallowed with `|| true`); `home/dot_zshrc.d/606-hermes.zsh.tmpl:7-11` aliases a `hermes-gateway.service`. None of these units exist in `home/private_dot_config/private_systemd/private_user/`.
**Why it's wrong:** The service silently never starts.
**Do this instead:** Ship the unit next to `home/private_dot_config/private_systemd/private_user/hermes-dashboard.service.tmpl`, or run the service as a stack under `home/dot_local/opt/stacks/`.

### Two deployment modes for the same service

**What happens:** Caddy exists as an apt package (`vps/run_once_after_530-install-caddy.sh.tmpl:13-19`) and as a container; Camofox as an npm install in `~/camofox` (`vps/532`) and as `home/dot_local/opt/stacks/camofox/`; OmniRoute and the Hermes dashboard as user units and as containers.
**Why it's wrong:** Both modes bind the same ports (80/443, 9119) and drift in version (OmniRoute is pinned separately in `home/dot_local/opt/stacks/omniroute/compose.yaml.tmpl:3`, `home/dot_local/opt/stacks/omniroute/Dockerfile:1` and `home/.chezmoidata/omniroute.yaml:7`).
**Do this instead:** On the VPS, run services only as stacks under `home/dot_local/opt/stacks/`; keep host-mode units for workstations.

### Orphan artifacts that look live

**What happens:** `home/.chezmoitemplates/common/caddyfile_hermes` defines `caddyfile/hermes` against `features.ai.hermes.dashboard.*` (absent from data) and nothing invokes it; `home/.chezmoidata/omniroute.yaml` and `termux.install.*`/`termux.paths` in `home/.chezmoidata/termux/data.yaml` are unreferenced; `home/private_dot_config/git/config.agents.inc.tmpl` is never included; `home/dot_local/opt/stacks/omniroute/Dockerfile` is unused (Compose uses `image:` only); `.pager` (`home/.chezmoi.yaml.tmpl:216-221`) is unused (`diff.pager` is hard-coded at `:299`); the Instivo scripts never pass their guard (`home/.chezmoitemplates/workplace/script_is_instivo:1-11`).
**Why it's wrong:** Edits to them have no effect, and copying them spreads broken references (invoking `caddyfile/hermes` fails the render under `missingkey=error`).
**Do this instead:** Wire them up or delete them; copy patterns from consumed files such as `home/.chezmoidata/ai_tools.yaml` + `unix/590`.

## Error Handling

**Strategy:** Fail fast inside scripts and let a failing script abort `chezmoi apply`; best-effort for optional host steps; render-time failures for missing data.

**Patterns:**
- Bash scripts get `set -euo pipefail` from `home/.chezmoitemplates/common/script_helper:1`; many also declare it directly. Termux scripts declare it themselves and use plain `echo`.
- PowerShell scripts set `$ErrorActionPreference = 'Stop'` and continue past per-package failures by checking `$LASTEXITCODE` and warning (`home/.chezmoiscripts/windows/run_onchange_before_201-install-winget-packages.ps1.tmpl:7,33-38`).
- A non-zero exit stops the apply; a failed `run_once_` is not recorded and re-runs next time.
- Optional host steps are suffixed `|| true` (`systemctl`, `ufw`, `zramctl`), e.g. `home/.chezmoiscripts/vps/run_once_after_530-install-caddy.sh.tmpl:27-28`.
- Release helpers validate tags with a regex and verify the jq fallback by SHA-256 (`home/.chezmoitemplates/common/script_release_helpers:101-119,172-176`). `github_latest_tag` returns 0 with empty output on network failure (`:157-160`), so callers' `|| exit 1` does not fire; check for an empty tag.
- Idempotency is per script: `command -v <tool>` short-circuits (`home/.chezmoiscripts/unix/run_once_after_536-install-atuin.sh.tmpl:11-15`), while some scripts delete and rebuild (`linux/206` removes `~/.fzf`; `unix/503` runs `mise implode`; `linux/223`/`224` remove previous builds).
- Errors in `home/.chezmoiignore.tmpl`, `home/.chezmoiexternals/*.toml.tmpl` or `home/.chezmoidata/` surface while chezmoi reads the source state, before any change. Errors in a file or script template (undefined key, failed `decrypt`) stop the apply at that entry; entries earlier in target-path order are already applied. Preview with `chezmoi diff` first.

## Cross-Cutting Concerns

**Logging:** `info`/`warn`/`error`/`success` with ANSI colors to stdout (`home/.chezmoitemplates/common/script_helper:4-7`); PowerShell `Write-Info`/`Write-Ok`/`Write-Warn` helpers; the classifier prints a detection summary only when stdin is a TTY (`home/.chezmoi.yaml.tmpl:229-247`); Caddy logs JSON to stdout (`Caddyfile.tmpl:11-14`); services log to `docker logs` (Hindsight and OmniRoute at debug level).
**Validation:** No automated validation in the tree. Manual tools: `chezmoi diff`, `chezmoi apply --dry-run --verbose`, `chezmoi execute-template`, `chezmoi data` (`README.md:213-217`); `require_cmd` checks and doctors in the sync CLIs; `hasKey`/`index`/`default` guards in templates.
**Authentication:** GPG is the only encryption backend (`home/.chezmoi.yaml.tmpl:290-295`, single `gpg.recipient` fingerprint; `gpg.program` from `:205-213` feeds git signing only, `home/private_dot_config/git/config.tmpl:40-41`). Secret handling classes:
- Encrypted targets (decrypted to `~`): `home/dot_zshrc.d/encrypted_{300,403,404,405}-*.zsh.asc`, `home/private_dot_ssh/encrypted_private_*`, `home/dot_aws/encrypted_private_credentials.asc`, `home/private_dot_coderabbit/encrypted_private_auth.json.asc`, `home/private_dot_zup-worker/encrypted_token.txt.asc`, `home/private_dot_config/glab-cli/encrypted_zup_token.txt.asc`, `home/dot_hermes/encrypted_private_*.asc`, `home/dot_camofox/cookies/encrypted_linkedin.txt.asc`, stack `encrypted_dot_env.asc` files, Synapse keys, OpenKnowledge deploy key, OmniRoute restore files.
- Templated (render-time `include … | decrypt`): `env.ANTHROPIC_AUTH_TOKEN` in `home/dot_claude/settings.json.tmpl:8`; `OPENAI_API_KEY` in `home/dot_codex/auth.json.tmpl:6`; `apiToken` in `home/dot_hindsight/coding-agent.json.tmpl:5`; `provider.omniroute.options.apiKey` in `home/private_dot_config/opencode/opencode.json.tmpl:20`; MCP `Authorization` headers and `oauthClientId` in `home/AppData/Roaming/devin/mcp_config.json.tmpl:22,31,55`; `OMNIROUTE_API_KEY` in `home/dot_zshrc.d/605-omniroute.zsh.tmpl:7`; `OPENAI_API_KEY` in `home/dot_zshrc.d/604-openclaude.zsh.tmpl:117`; `api_key` in `home/private_dot_wakatime.cfg.tmpl:3`; `token` in `home/private_dot_config/glab-cli/private_config.yml.tmpl:78`; `database.args.password`, `registration_shared_secret`, `macaroon_secret_key`, `form_secret` in `home/dot_local/opt/stacks/synapse/data/homeserver.yaml.tmpl:41,59,62,63`.
- Runtime env references (resolved by the service from a decrypted `.env`): `${HINDSIGHT_API_TENANT_API_KEY}`, `${HINDSIGHT_POSTGRES_PASSWORD}`, `${HINDSIGHT_LLM_API_KEY}`, `${HINDSIGHT_API_MCP_AUTH_TOKEN}` (`home/dot_local/opt/stacks/hindsight/compose.yaml.tmpl:26,36,49,72`); `${POSTGRES_ADMIN_PASSWORD}`, `${SYNAPSE_POSTGRES_PASSWORD}` (`home/dot_local/opt/stacks/postgres/compose.yaml.tmpl:15-19`); `${QDRANT_API_KEY}` (`omniroute/compose.yaml.tmpl:50`); `${QDRANT__SERVICE__API_KEY}` (`qdrant/compose.yaml.tmpl:17`); `${OMNIROUTE_API_KEY}`, `${COMPOSIO_API_KEY}`, `${HINDSIGHT_API_MCP_AUTH_TOKEN}` in `home/dot_hermes/config.yaml.tmpl:421,1741,1747,1752`; Compose `secrets:` `codeberg_deploy_key`/`codeberg_known_hosts` (`home/dot_local/opt/stacks/openknowledge/compose.yaml.tmpl:25-42`).
- Plaintext: a pattern scan found no uncommented credential literals (matches are commented examples only).
- Permissions: `home/dot_keys/` and the stack `encrypted_dot_env.asc`/`encrypted_*-key.txt.asc` files lack `private_`, so their decrypted targets get default (umask) permissions; the `encrypted_private_*` files get 0600.

---

*Architecture analysis: 2026-12-10*
