---
last_mapped_commit: ab483ce027207e84d14b08cbf8c1d2e505e6e81c
last_mapped_at: 2026-12-10
---
# Codebase Structure

**Analysis Date:** 2026-12-10

## Directory Layout

```
chezmoi/                                   # repo root = chezmoi working tree (~/.local/share/chezmoi)
├── .chezmoiroot                           # contains "home": source state root
├── .gitattributes                         # `* text=auto eol=lf`
├── .gitignore                             # ignores `.claude/` (local GSD install)
├── README.md                              # usage, bootstrap, profiles (pt-BR); not applied
├── docs/                                  # pt-BR technical docs; not applied
├── .planning/codebase/                    # GSD codebase map (untracked)
└── home/                                  # chezmoi source state → applied to ~ (256 tracked files)
    ├── .chezmoi.yaml.tmpl                 # machine classifier → ~/.config/chezmoi/chezmoi.yaml
    ├── .chezmoiignore.tmpl                # target-path deny-lists (OS, Termux, VPS, omarchy, Itau)
    ├── .chezmoidata/                      # static data, 17 files, loaded on every machine
    │   ├── ai_tools.yaml  idea.yaml  ollama.yaml  omniroute.yaml  repos.json
    │   ├── darwin/                        # fonts.yaml, packages.toml
    │   ├── linux/                         # fonts.yaml, kernels.yaml, linux.wm.json
    │   │   └── packages/                  # archlinux.yaml, ubuntu.json, ubuntu-gui.json
    │   ├── termux/                        # data.yaml
    │   ├── vps/                           # features.yaml
    │   └── windows/                       # fonts.yaml, packages.yaml
    ├── .chezmoiexternals/                 # 7 *.toml.tmpl upstream downloads
    ├── .chezmoiscripts/                   # 50 provisioning scripts (no target dir created)
    │   ├── linux/                         # 24 bash
    │   ├── unix/                          # 10 bash (Linux, macOS, Termux)
    │   ├── darwin/                        # 5 bash
    │   ├── vps/                           # 4 bash
    │   ├── windows/                       # 4 PowerShell (*.ps1.tmpl)
    │   └── termux/                        # 3 bash
    ├── .chezmoitemplates/                 # 17 partials (guards, helpers)
    │   ├── common/  linux/  darwin/  windows/  workplace/
    ├── AppData/Roaming/devin/             # Windows only: Devin MCP config
    ├── dot_aws/                           # ~/.aws
    ├── dot_bashrc                         # ~/.bashrc (standalone, no ~/.zshrc.d)
    ├── dot_camofox/cookies/               # ~/.camofox/cookies (encrypted cookie)
    ├── dot_claude/                        # ~/.claude/settings.json
    ├── dot_claude-code-router/            # ~/.claude-code-router/config.json
    ├── dot_codex/                         # ~/.codex (config, auth, OmniRoute profile)
    ├── dot_hermes/                        # ~/.hermes (Hermes agent config + encrypted state)
    ├── dot_hindsight/                     # ~/.hindsight/coding-agent.json
    ├── dot_keys/                          # ~/.keys (encrypted single-value keys)
    ├── dot_local/
    │   ├── bin/                           # hermes-sync, omniroute-sync (VPS only)
    │   └── opt/
    │       ├── dockge/                    # Dockge compose (started by vps/505)
    │       └── stacks/                    # 13 Docker Compose stacks
    ├── dot_m2/                            # ~/.m2/settings.xml
    ├── dot_qwen/                          # ~/.qwen/settings.json
    ├── dot_screenlayout/                  # i3 monitor layout scripts
    ├── dot_zprofile.tmpl                  # ~/.zprofile (MacPorts PATH on macOS only)
    ├── dot_zshrc.tmpl                     # ~/.zshrc loader
    ├── dot_zshrc.d/                       # 23 zsh modules (19 *.zsh.tmpl + 4 encrypted)
    ├── private_dot_coderabbit/            # ~/.coderabbit (encrypted auth)
    ├── private_dot_config/                # ~/.config (47 files)
    ├── private_dot_mozilla/               # ~/.mozilla/firefox profiles
    ├── private_dot_ssh/                   # ~/.ssh keys + known_hosts
    ├── private_dot_wakatime.cfg.tmpl      # ~/.wakatime.cfg
    └── private_dot_zup-worker/            # ~/.zup-worker (encrypted token)
```

## Directory Purposes

**Repo root:**
- Purpose: Git working tree; only `home/` is chezmoi source state.
- Contains: `.chezmoiroot`, git metadata files, `README.md`, `docs/`.
- Key files: `.chezmoiroot`, `.gitattributes`, `README.md`

**`docs/`:**
- Purpose: Human documentation (pt-BR), outside the source state.
- Contains: `README.md` (index), `arquitetura.md`, `estrutura.md`, `stack-e-integracoes.md`, `convencoes-e-testes.md`, `pontos-de-atencao.md`.
- Key files: `docs/arquitetura.md`, `docs/estrutura.md` (they reference `ci/` and `.forgejo/`, which are absent from the tree).

**`home/.chezmoidata/`:**
- Purpose: Static template data merged under the config `data`; read on every command on every machine.
- Contains: YAML/JSON/TOML; keys namespaced by platform.
- Key files:
  - `home/.chezmoidata/ai_tools.yaml`: `features.ai.*` flags + `ai_tools.{npm,curl,github}` (11 + 10 + 1 entries).
  - `home/.chezmoidata/linux/packages/archlinux.yaml`: `packages.linux.arch.{aur,core,extra,multilib,devops,virtualisation}`.
  - `home/.chezmoidata/linux/packages/ubuntu.json`: `packages.linux.ubuntu.{apt,ppas,sources,debs}`.
  - `home/.chezmoidata/linux/packages/ubuntu-gui.json`: `packages.linux.ubuntu.{gui,not_in_repos}` (names the VPS skips). Its `ppas`/`sources`/`debs` name lists are shadowed: data files merge maps recursively, replace lists, and the lexically later file (`ubuntu.json`) wins.
  - `home/.chezmoidata/linux/linux.wm.json`: `packages.linux.wm[]` (i3, niri; ubuntu/arch flavors).
  - `home/.chezmoidata/linux/kernels.yaml`: `linux.{arch,cachyos}.kernels`.
  - `home/.chezmoidata/darwin/packages.toml`: `packages.homebrew.{tap,brew,cask,mas}`, `packages.macports`.
  - `home/.chezmoidata/windows/packages.yaml`: `packages.windows.{winget,scoop.{buckets,packages}}`.
  - `home/.chezmoidata/{linux,darwin,windows}/fonts.yaml`: `fonts.<os>.nerdfonts`.
  - `home/.chezmoidata/ollama.yaml`: `features.ollama.{version,path,environments,localmodels,models}`.
  - `home/.chezmoidata/idea.yaml`: `features.idea.{install.<os>,version,workplaces}`.
  - `home/.chezmoidata/repos.json`: `features.repos.*`, `repos.{personal,work.workplaces,other}`.
  - `home/.chezmoidata/vps/features.yaml`: `features.{dockge,tailscale,hermes.*}` (global despite the directory name).
  - `home/.chezmoidata/termux/data.yaml`: `termux.{install,ssh,paths}` (only `termux.ssh.*` is consumed).
  - `home/.chezmoidata/omniroute.yaml`: `omniroute.install.*` (not consumed by any template).

**`home/.chezmoiexternals/`:**
- Purpose: Upstream archives, files and git repos fetched into `~/.config`.
- Contains: `atuin.toml.tmpl` (`.config/atuin/themes`), `git.toml.tmpl` (`.config/git/themes/catppuccin.gitconfig`), `i3.toml.tmpl` (`.config/polybar`, `.config/rofi`, Linux only), `tmux.toml.tmpl` (`.config/tmux/plugins/tpm`), `wallpapers.toml.tmpl` (`.config/wallpapers`, non-headless/non-ephemeral), `firefox.toml.tmpl` and `icons.toml.tmpl` (all entries commented).
- Key files: `home/.chezmoiexternals/i3.toml.tmpl`, `home/.chezmoiexternals/tmux.toml.tmpl`

**`home/.chezmoiscripts/linux/`:**
- Purpose: Linux host provisioning (Arch-based, Ubuntu, WSL, VPS).
- Contains (target names): before `100-install-linux-kernels`, `102-configure-swapfile-zram`, `103-install-rtl8821ce-driver`, `104-install-cirrus-driver-for-macbook`, `199-install-paru`, `201-install-arch-packages` (onchange), `202-install-ubuntu-packages` (onchange), `204-init-zsh`, `205-configure-keyboard-xorg`, `206-install-fzf`, `207-install-nix`, `214-install-devops`, `215-install-virtualisation`, `216-install-wm`, `220-configure-bluetooth-arch`, `223-compile-nvim`, `224-compile-tmux`; after `504-install-ollama`, `505-install-ollama-models` (onchange), `506-install-fonts` (onchange), `527-install-delta`, `533-install-idea-community`, `554-install-openvpn3`, `655-configure-vpn-instivo` (both legacy, never pass their guard).
- Key files: `home/.chezmoiscripts/linux/run_onchange_before_202-install-ubuntu-packages.sh.tmpl`, `home/.chezmoiscripts/linux/run_once_before_216-install-wm.sh.tmpl`

**`home/.chezmoiscripts/unix/`:**
- Purpose: Cross-POSIX tooling for Linux, macOS and Termux (ignored on Windows, `home/.chezmoiignore.tmpl:25-30`, and with all scripts on the `omarchy` host).
- Contains: after `503-install-mise`, `521-install-speckit-github-cli`, `524-install-cursor-cli`, `528-install-glab` (Zup only), `529-install-lazygit`, `534-install-wakatime-cli`, `536-install-atuin`, `556-configure-tailscale`, `590-install-ai-tools`, `605-clone-my-repos` (onchange).
- Key files: `home/.chezmoiscripts/unix/run_once_after_590-install-ai-tools.sh.tmpl`, `home/.chezmoiscripts/unix/run_onchange_after_605-clone-my-repos.sh.tmpl`

**`home/.chezmoiscripts/darwin/`, `windows/`, `termux/`, `vps/`:**
- Purpose: Platform-specific provisioning.
- Contains: darwin `225-compile-tmux` (before), `501-install-darwin-packages-macports`, `502-install-darwin-packages-homebrew` (onchange), `504-install-ollama-darwin`, `530-install-idea-community`; windows `201-install-winget-packages`, `202-install-scoop-packages` (onchange before), `528-install-glab` (Zup only), `530-install-idea-community`; termux `099-termux-base-packages` (before), `100-termux-ssh-setup`, `101-termux-tailscale`; vps `505-install-dockge`, `530-install-caddy`, `531-install-agentmemory`, `532-install-camofox`.
- Key files: `home/.chezmoiscripts/vps/run_once_after_505-install-dockge.sh.tmpl`, `home/.chezmoiscripts/windows/run_onchange_before_201-install-winget-packages.ps1.tmpl`

**`home/.chezmoitemplates/`:**
- Purpose: Partials included with `{{ template "<dir>/<name>" . }}`.
- Contains: `common/` (`script_helper`, `script_release_helpers`, `script_eval_mise`, `script_validate_completions_path`, `script_is_not_ephemeral`, `script_is_not_headless`, `caddyfile_hermes`), `linux/` (`script_linux_only`, `script_arch_based_only`, `script_ubuntu_only`), `darwin/script_darwin_only`, `windows/script_windows_only`, `workplace/` (`script_is_vps`, `script_is_not_vps`, `script_is_zup`, `script_is_not_zup`, `script_is_instivo`).
- Key files: `home/.chezmoitemplates/common/script_helper`, `home/.chezmoitemplates/common/script_release_helpers`, `home/.chezmoitemplates/linux/script_arch_based_only`

**`home/dot_zshrc.d/`:**
- Purpose: zsh modules sourced in glob order by `~/.zshrc`.
- Contains: `099-zshenv`, `100-install-zinit`, `101-zinit-plugins`, `102-history`, `103-fzf`, `104-keybindings`, `190-zsh-vi-mode`, `200-aliases`, `200-atuin`, `201-git-aliases`, `302-aider`, `311-ollama`, `312-source-composio`, `504-zup`, `604-openclaude`, `605-omniroute`, `606-hermes`, `999-autoload-compinit`, `termux` (all `.zsh.tmpl`); `encrypted_300-ai-api-keys`, `encrypted_403-instivo`, `encrypted_404-zup-keys`, `encrypted_405-github-keys` (`.zsh.asc`).
- Key files: `home/dot_zshrc.tmpl`, `home/dot_zshrc.d/099-zshenv.zsh.tmpl`, `home/dot_zshrc.d/999-autoload-compinit.zsh.tmpl`

**`home/private_dot_config/`:**
- Purpose: `~/.config` (directory mode 0700).
- Contains:

| Group | Entries |
|-------|---------|
| Terminal and prompt | `kitty/kitty.conf`, `wezterm/wezterm.lua.tmpl`, `tmux/tmux.conf.tmpl`, `starship.toml` |
| Linux desktop | `hypr/` (`hyprland.conf`, `hyprland.conf.save`), `i3/` (`config`, `scripts/executable_literal_empty_workspace`), `niri/` (`config.kdl`, `cfg/*.kdl` ×8), `picom/picom.conf`, `dunst/empty_dunstrc`, `autostart/monitor-setup.desktop`, `xorg.conf.d/20-keyboard.conf`, `networkmanager_dmenu/empty_config.ini`, `greenclip.toml` |
| CLI tools | `bat/` (`config`, `themes/Catppuccin Mocha.tmTheme`), `git/` (`config.tmpl` + 6 `config.<ctx>.inc.tmpl`), `glab-cli/` (`private_config.yml.tmpl`, `encrypted_zup_token.txt.asc`), `mise/config.toml.tmpl`, `rbw/config.json`, `private_atuin/private_config.toml.tmpl`, `homebrew/{Brewfile,Caskfile,Masfile}.tmpl` |
| AI and editors | `aichat/config.yaml.tmpl`, `opencode/{opencode.json.tmpl,tui.json.tmpl}`, `herdr/config.toml.tmpl`, `private_Antigravity/User/settings.json.tmpl` |
| User services | `private_systemd/private_user/{hermes-dashboard,omniroute}.service.tmpl` |

- Key files: `home/private_dot_config/git/config.tmpl`, `home/private_dot_config/mise/config.toml.tmpl`, `home/private_dot_config/opencode/opencode.json.tmpl`

**`home/dot_local/opt/stacks/`:**
- Purpose: VPS Docker Compose projects, one directory per service; rendered to `~/.local/opt/stacks/` (Dockge's stacks dir).
- Contains:

| Stack | Files | Image | Networks (creates / joins) | Host ports |
|-------|-------|-------|----------------------------|------------|
| `caddy` | `compose.yaml.tmpl`, `Caddyfile.tmpl` | `caddy:alpine` | joins `edge-network` | 80, 443, 443/udp, 3001, 6333, 8008, 8084, 8085, 8642, 9119, 9999, 20128, 20129, 20132 |
| `camofox` | `compose.yaml.tmpl`, `encrypted_dot_env.asc` | `ghcr.io/jo-inc/camofox-browser:1.19.0` | creates `camofox-network` | 9377, 6080, 5901 |
| `hermes` | `compose.yaml.tmpl` (env from `~/.hermes/.env`) | `nousresearch/hermes-agent:v0.23.6` | joins `edge-network`, `hindsight-network`, `camofox-network`, `openknowledge-network` | none (expose 8642, 9119) |
| `hindsight` | `compose.yaml.tmpl`, `encrypted_dot_env.asc` | `ghcr.io/vectorize-io/hindsight:1.2.3` | creates `hindsight-network`; joins `postgres-network`, `edge-network` | none (expose 8888, 9999) |
| `ollama` | `compose.yaml.tmpl`, `encrypted_dot_env.asc` | `ollama/ollama:latest` | joins `edge-network` | none (expose 11434) |
| `omniroute` | `compose.yaml.tmpl`, `encrypted_dot_env.asc`, `Dockerfile` (unused), `restore/` | `ghcr.io/cheaper-inference/omniroute:3.8.55-web-bun` | creates `omniroute-network`; joins `edge-network`, `redis-network`, `qdrant-network` | none (expose 20128, 20129, 20132) |
| `openknowledge` | `compose.yaml.tmpl`, `Dockerfile`, `entrypoint.sh`, `secrets/` | built locally as `openknowledge:latest` | creates `openknowledge-network`; joins `edge-network` | none (expose 8080) |
| `openwebui` | `compose.yaml.tmpl` | `ghcr.io/open-webui/open-webui:v0.14.0` | joins `edge-network`, `omniroute-network` | none (expose 8080) |
| `postgres` | `compose.yaml.tmpl`, `encrypted_dot_env.asc`, `init-databases.sh` | `pgvector/pgvector:pg18` | creates `postgres-network` | none |
| `qdrant` | `compose.yaml.tmpl`, `encrypted_dot_env.asc` | `qdrant/qdrant:v1.20` | creates `qdrant-network`; joins `edge-network` | none |
| `redis` | `compose.yaml.tmpl` | `redis:8.6.5-alpine` | creates `redis-network` | none (expose 6379) |
| `synapse` | `compose.yaml.tmpl`, `encrypted_dot_env.asc`, 4 `encrypted_*-key.txt.asc`, `data/` (`homeserver.yaml.tmpl`, 3 `*.log.config.tmpl`, 3 `encrypted_*.signing.key.asc`) | `ghcr.io/element-hq/synapse:sha-78f7dba` | creates `synapse-network`; joins `postgres-network`, `edge-network` | none (expose 8008) |
| `uptime-kuma` | `compose.yaml.tmpl` | `louislam/uptime-kuma:2` | joins `edge-network` | 3001 |

- Key files: `home/dot_local/opt/stacks/caddy/Caddyfile.tmpl`, `home/dot_local/opt/stacks/postgres/init-databases.sh`, `home/dot_local/opt/stacks/synapse/data/homeserver.yaml.tmpl` (uses one of the three server names present in `data/`).

**`home/dot_local/opt/dockge/`:**
- Purpose: Stack manager outside `stacks/`.
- Contains: `compose.yaml.tmpl` (`louislam/dockge:1`, host port 5001, Docker socket, `~/.local/opt/stacks` mounted at the same path).
- Key files: `home/dot_local/opt/dockge/compose.yaml.tmpl`

**`home/dot_local/bin/`:**
- Purpose: Operator CLIs deployed to `~/.local/bin` on the VPS only (`home/.chezmoiignore.tmpl:84-85`).
- Contains: `executable_hermes-sync` (337 lines), `executable_omniroute-sync` (1671 lines).
- Key files: both.

**`home/dot_hermes/`:**
- Purpose: Hermes agent home, bind-mounted into the `hermes` container at `/opt/data`.
- Contains: `config.yaml.tmpl` (Hermes config; no template actions, `${VAR}` references), `encrypted_private_dot_env.asc`, `encrypted_private_google_token.json.asc`, `encrypted_private_matrix-recovery-key.txt.asc`, `hindsight/private_config.json.tmpl`, `home/documents/encrypted_*.pdf.asc`, `home/dot_config/himalaya/config.toml.tmpl`, `skills/devops/linkedin-camofox-cookie-import/SKILL.md.tmpl`.
- Key files: `home/dot_hermes/config.yaml.tmpl`

**`home/dot_keys/`:**
- Purpose: Single-value encrypted keys used by templates; also deployed to `~/.keys/`.
- Contains: `encrypted_{omniroute-key,omniroute-key-zup,hindsight-key,wakatime-key,bulk-metadata-edit-key}.txt.asc`.
- Key files: `home/dot_keys/encrypted_omniroute-key.txt.asc`

**`home/private_dot_ssh/`:**
- Purpose: `~/.ssh` (0700).
- Contains: encrypted private keys `encrypted_private_id_ed25519_{itau,personal,vps,zup}.asc`, `encrypted_private_id_ed25519_itau.pub.asc`, `encrypted_private_readonly_ssh-key-oracle-dev-2.key.asc`; plaintext public keys `id_ed25519_{personal,vps,zup}.pub`, `private_readonly_ssh-key-oracle-dev-2.key.pub`; `private_known_hosts.tmpl`. No `config` file.
- Key files: `home/private_dot_ssh/private_known_hosts.tmpl`

**AI tool homes (`home/dot_claude/`, `home/dot_codex/`, `home/dot_qwen/`, `home/dot_hindsight/`, `home/dot_claude-code-router/`, `home/AppData/Roaming/devin/`):**
- Purpose: Per-tool configs wired to OmniRoute/Hindsight.
- Contains: `dot_claude/settings.json.tmpl`; `dot_codex/{private_config.toml.tmpl,auth.json.tmpl,omniroute.config.toml.tmpl}`; `dot_qwen/settings.json.tmpl`; `dot_hindsight/coding-agent.json.tmpl`; `dot_claude-code-router/config.json`; `AppData/Roaming/devin/mcp_config.json.tmpl`.
- Key files: `home/dot_hindsight/coding-agent.json.tmpl`, `home/AppData/Roaming/devin/mcp_config.json.tmpl`

**Other dotfiles:**
- `home/dot_aws/` (`private_config.tmpl`, `encrypted_private_credentials.asc`), `home/dot_m2/settings.xml.tmpl`, `home/dot_screenlayout/` (`executable_i3_detect_displays.sh`, `executable_monitor.sh.tmpl`), `home/private_dot_mozilla/private_firefox/` (`profiles.ini.tmpl`, `installs.ini.tmpl`, two `user.js.tmpl` profiles), `home/private_dot_coderabbit/encrypted_private_auth.json.asc`, `home/private_dot_zup-worker/encrypted_token.txt.asc`, `home/dot_camofox/cookies/encrypted_linkedin.txt.asc`, `home/private_dot_wakatime.cfg.tmpl`, `home/dot_bashrc`, `home/dot_zprofile.tmpl`.

## Key File Locations

**Entry Points:**
- `README.md:17-35`: Bootstrap commands (Linux/WSL/macOS, Arch, Windows).
- `home/.chezmoi.yaml.tmpl`: Rendered by `chezmoi init`; classifies the machine.
- `home/.chezmoiignore.tmpl`: Per-apply selection.
- `home/dot_zshrc.tmpl`: Interactive shell entry.
- `home/dot_local/opt/dockge/compose.yaml.tmpl`: VPS stack manager.
- `home/dot_local/opt/stacks/caddy/Caddyfile.tmpl`: Public routing on the VPS.
- `home/dot_local/bin/executable_hermes-sync`, `home/dot_local/bin/executable_omniroute-sync`: State backup/restore.

**Configuration:**
- `.chezmoiroot`: Source-state root (`home`).
- `.gitattributes`: LF normalization.
- `home/.chezmoi.yaml.tmpl:287-299`: chezmoi settings (`edit`, `encryption: gpg`, `gpg.recipient`, `gpg.args`, `diff`).
- `home/.chezmoidata/vps/features.yaml`, `home/.chezmoidata/ai_tools.yaml`, `home/.chezmoidata/ollama.yaml`, `home/.chezmoidata/idea.yaml`, `home/.chezmoidata/repos.json`: Feature flags and lists.
- `home/private_dot_config/git/config.tmpl`: Git defaults + identity selection.
- `home/private_dot_config/mise/config.toml.tmpl`: Runtime versions (node, java, go, python, uv, global npm tools).

**Core Logic:**
- `home/.chezmoitemplates/common/script_helper`: `set -euo pipefail` + log helpers for every bash script.
- `home/.chezmoitemplates/common/script_release_helpers`: `require_jq`, `github_latest_tag`, `gitlab_latest_tag`.
- `home/.chezmoiscripts/unix/run_once_after_590-install-ai-tools.sh.tmpl`: Data-driven AI tool installer.
- `home/.chezmoiscripts/linux/run_onchange_before_201-install-arch-packages.sh.tmpl`, `home/.chezmoiscripts/linux/run_onchange_before_202-install-ubuntu-packages.sh.tmpl`: System package installers.
- `home/.chezmoiscripts/vps/`: VPS host services (Dockge, Caddy, agentmemory, Camofox).
- `home/dot_local/opt/stacks/*/compose.yaml.tmpl`: Service definitions.

**Testing:**
- Not detected. No test files, CI workflow or validation scripts exist in the working tree; `ci/` and `.forgejo/workflows/validate.yml` are referenced by `README.md:218-221` and `docs/convencoes-e-testes.md:169-263` but absent.

## Naming Conventions

**Files:**
- chezmoi file attributes, in this order: `encrypted_`, `private_`, `readonly_`, `empty_`, `executable_`, `dot_`; suffix `.tmpl` renders as a Go template; encrypted files end in `.asc`. Example: `home/private_dot_ssh/encrypted_private_readonly_ssh-key-oracle-dev-2.key.asc` → `~/.ssh/ssh-key-oracle-dev-2.key`.
- `literal_` ends attribute parsing: `home/private_dot_config/i3/scripts/executable_literal_empty_workspace` → executable `~/.config/i3/scripts/empty_workspace`.
- `empty_` keeps an empty file: `home/private_dot_config/dunst/empty_dunstrc`, `home/private_dot_config/networkmanager_dmenu/empty_config.ini`.
- Scripts: `run_<once|onchange>_<before|after>_<NNN>-<kebab-description>.<sh|ps1>.tmpl` (e.g. `run_once_after_536-install-atuin.sh.tmpl`). Three Linux scripts omit `.sh` and run via shebang (`104-install-cirrus-driver-for-macbook.tmpl`, `223-compile-nvim.tmpl`, `224-compile-tmux.tmpl`); give new scripts an extension.
- Script number ranges (`README.md:137-144`): `099–199` base system, `200–299` system packages and core tools, `500–599` runtimes and tools, `600–699` post-configuration. Numbers order scripts only within one directory.
- Zsh modules: `NNN-<name>.zsh.tmpl`; secrets `encrypted_NNN-<name>.zsh.asc`. Observed bands: `099` env, `1xx` plugins/history/keys, `2xx` aliases/atuin, `3xx` AI keys and local AI, `4xx` encrypted work/GitHub keys, `5xx` work, `6xx` AI gateways/agents, `999` compinit; `termux.zsh.tmpl` is unnumbered and loads last.
- Template partials: `<area>/script_<predicate>` without extension; predicates `script_is_<x>`, `script_is_not_<x>`, `script_<os>_only`, `script_<distro>_only`; helpers `script_helper`, `script_release_helpers`, `script_eval_mise`, `script_validate_completions_path`; named defines `caddyfile/<name>`.
- Data files: `<topic>.yaml|json|toml` at the root or under `<platform>/`; keys namespaced by platform or package manager (`packages.linux.*`, `packages.windows.*`, `packages.homebrew`, `packages.macports`), `fonts.<os>.*`, `features.<feature>.*`. Reusing a map path across files merges it; reusing a list or scalar path lets the lexically later file replace it, so give each list exactly one owning file.
- Externals: `<topic>.toml.tmpl`, one TOML table per target path (`[".config/tmux/plugins/tpm"]`).
- Stacks: `compose.yaml.tmpl`; secrets `encrypted_dot_env.asc` (→ `.env`), extra secrets `encrypted_<name>-key.txt.asc`; `container_name` equals the stack directory name; networks `<service>-network` plus the shared `edge-network`.
- Git includes: `config.<context>.inc.tmpl` (`personal`, `personal-ssh`, `zup`, `itau`, `vps`, `agents`).
- Comments and log messages mix pt-BR and English; most scripts and shell templates end with a `# vim: filetype=…` modeline.

**Directories:**
- `dot_<name>` → `~/.<name>`; `private_dot_<name>` when the directory must be 0700 (`.config`, `.ssh`, `.mozilla`, `.coderabbit`, `.zup-worker`); nested `private_` for restricted subdirs (`private_systemd/private_user`, `private_atuin`, `private_Antigravity`, `private_firefox`).
- Platform subdirectories: `linux`, `darwin`, `windows`, `termux`, `vps`, `unix` (scripts only), `common`/`workplace` (templates only).
- Windows-only targets live under `home/AppData/` (ignored on non-Windows by `home/.chezmoiignore.tmpl:15`).

## Where to Add New Code

**New provisioning script:**
- Primary code: `home/.chezmoiscripts/<platform>/run_<once|onchange>_<before|after>_<NNN>-<desc>.sh.tmpl`. Use `unix/` for Linux + macOS + Termux, `vps/` for VPS-only services, `windows/*.ps1.tmpl` for PowerShell.
- Header order: `#!/usr/bin/env bash`, `{{ template "common/script_helper" . }}`, then `{{ template "common/script_is_not_ephemeral" . }}`, an OS guard (`linux/script_linux_only`, `linux/script_arch_based_only`, `linux/script_ubuntu_only`, `darwin/script_darwin_only`), then `workplace/*` guards, then the feature-flag check (`home/.chezmoiscripts/vps/run_once_after_505-install-dockge.sh.tmpl:1-10`).
- VPS-sensitive Linux scripts: add `{{ if .settings.vps }}info "…"; exit 0{{ end }}` (`home/.chezmoiscripts/linux/run_once_before_216-install-wm.sh.tmpl:10-13`). To drop a script entirely, add its target name (`.chezmoiscripts/linux/<NNN>-<desc>.sh`) to `home/.chezmoiignore.tmpl`.
- Data-consuming scripts: use `run_onchange_` and render the data into the body, or add `# Hash: {{ <data> | toJson | sha256sum }}` (`home/.chezmoiscripts/windows/run_onchange_before_201-install-winget-packages.ps1.tmpl:4`).
- Release-downloaded binaries: include `common/script_release_helpers` after `common/script_helper` and follow `home/.chezmoiscripts/unix/run_once_after_536-install-atuin.sh.tmpl`.
- PowerShell: `$ErrorActionPreference = 'Stop'` plus the `Write-Info`/`Write-Ok`/`Write-Warn` helpers (`home/.chezmoiscripts/windows/run_onchange_before_202-install-scoop-packages.ps1.tmpl:7-11`).
- Tests: Not applicable (no harness); preview with `chezmoi execute-template < <file>` and `chezmoi apply --dry-run --verbose`.

**New package, font, runtime or repo:**
- Arch: `home/.chezmoidata/linux/packages/archlinux.yaml` (`core`, `extra`, `multilib`, `aur`, `devops.{arch,aur}`, `virtualisation.arch`).
- Ubuntu: `home/.chezmoidata/linux/packages/ubuntu.json` (`apt`, `ppas`, `sources`, `debs`); GUI-only or not-in-repo names also go into `home/.chezmoidata/linux/packages/ubuntu-gui.json` (`gui`, `not_in_repos`) so the VPS skips them.
- macOS: `home/.chezmoidata/darwin/packages.toml` (`packages.homebrew.{tap,brew,cask,mas}`, `packages.macports`).
- Windows: `home/.chezmoidata/windows/packages.yaml` (`winget`, `scoop.{buckets,packages}`).
- Window manager packages: `home/.chezmoidata/linux/linux.wm.json`.
- Fonts: `home/.chezmoidata/<os>/fonts.yaml`.
- Language runtimes and global npm tools: `home/private_dot_config/mise/config.toml.tmpl` `[tools]`.
- Repos to clone: `home/.chezmoidata/repos.json` (`personal`, `other`, `work.workplaces[].repos`).

**New AI tool:**
- Implementation: one entry in `home/.chezmoidata/ai_tools.yaml` under `npm` (`name`, `package`), `curl` (`name`, `url`, `shell`) or `github` (`name`, `url`), with `feature_flag` (`harness`, `harness_tools`, `spec_tools`, `multiplexer`, `composio.install`) and optional `env`, `completions_cmd`, `block_on_workplace`. No script change is needed (`home/.chezmoiscripts/unix/run_once_after_590-install-ai-tools.sh.tmpl:14-72`).
- Client config pointing at the gateway: model it on `home/private_dot_config/opencode/opencode.json.tmpl` (key from `home/dot_keys/` via `include … | decrypt | trim`, Zup override) but use the HTTPS hostname and `.chezmoi.homeDir` paths.

**New zsh module:**
- Implementation: `home/dot_zshrc.d/NNN-<name>.zsh.tmpl`; number it after any module whose variables it reads.
- Conditional module: wrap the whole body in `{{ if … }}…{{ end }}` (`home/dot_zshrc.d/termux.zsh.tmpl:1,165`).
- Secrets: `chezmoi add --encrypt ~/.zshrc.d/NNN-<name>.zsh` → `home/dot_zshrc.d/encrypted_NNN-<name>.zsh.asc`.

**New app config:**
- Implementation: `home/private_dot_config/<app>/<file>`; add `.tmpl` only when the content uses data, and build paths from `{{ .chezmoi.homeDir }}` / `.dirs.*`.
- Selection: add `.config/<app>/**` to the OS blocks, the `omarchy` block (`home/.chezmoiignore.tmpl:90-135`) and the `Itau` block (`:138-185`) as needed; both host blocks are deny-lists, so new paths deploy there unless listed.
- User services: `home/private_dot_config/private_systemd/private_user/<name>.service.tmpl` using `%h` or `{{ .chezmoi.homeDir }}`, plus the script that enables it.

**New secret:**
- Whole file: `chezmoi add --encrypt <target>` → `encrypted_[private_]<name>.asc` beside the target's source path; keep `private_` for anything that must be 0600.
- Value inside a template: `home/dot_keys/encrypted_<name>.txt.asc` consumed with `{{ include (joinPath .chezmoi.sourceDir "dot_keys" "encrypted_<name>.txt.asc") | decrypt | trim }}`.
- Service secret: variables in `home/dot_local/opt/stacks/<svc>/encrypted_dot_env.asc`, referenced as `${VAR}` in the compose file; file secrets via Compose `secrets:` (`home/dot_local/opt/stacks/openknowledge/compose.yaml.tmpl:25-42`).
- Never commit plaintext values; the recipient is `gpg.recipient` in `home/.chezmoi.yaml.tmpl:292-293`.

**New VPS stack:**
- Implementation: `home/dot_local/opt/stacks/<svc>/compose.yaml.tmpl` with `container_name: <svc>`, `restart: unless-stopped`, `expose` instead of `ports`, `networks: [edge-network]` (`external: true`) plus a named `<svc>-network` if others must reach it, and mounts from `{{ .chezmoi.homeDir }}`.
- Secrets: `chezmoi add --encrypt ~/.local/opt/stacks/<svc>/.env` → `encrypted_dot_env.asc`.
- Public route: add a site block with `import common` and `reverse_proxy <svc>:<port>` to `home/dot_local/opt/stacks/caddy/Caddyfile.tmpl`; add a host port to `home/dot_local/opt/stacks/caddy/compose.yaml.tmpl:37-51` only for a plain-HTTP site.
- Start: Dockge or `docker compose up -d`; no install script per stack.
- Backup of runtime state: follow `home/dot_local/bin/executable_omniroute-sync` (selective export + `chezmoi add --encrypt`).

**New feature flag:**
- Machine-dependent: add to `$features` in `home/.chezmoi.yaml.tmpl:180-195` (needs `chezmoi init` on every machine).
- Fixed choice: add `features.<name>.*` to a file in `home/.chezmoidata/`; the value is global, so gate consumers with `.settings.*`.
- Verify with `chezmoi data`.

**New machine class or workplace:**
- Detection: extend the hostname/env heuristics and `$workplace`/`$profile` in `home/.chezmoi.yaml.tmpl:50-60`, expose new facts through `$data.settings` (`:250-276`).
- Selection: add a deny-list block to `home/.chezmoiignore.tmpl` and a guard `home/.chezmoitemplates/workplace/script_is_<x>`.
- Git identity: `home/private_dot_config/git/config.<x>.inc.tmpl` plus a branch in `home/private_dot_config/git/config.tmpl:48-66`.

**New guard or shared helper:**
- Guard: `home/.chezmoitemplates/<area>/script_<predicate>` containing `{{ if <condition fails> }}exit 0{{ end }}`; include it with `{{ template "<area>/script_<predicate>" . }}`. Guards that log must be included after `common/script_helper`.
- Helper functions: `home/.chezmoitemplates/common/` (document required include order at the top, as `script_release_helpers:10-11` does).

**New external:**
- Implementation: `home/.chezmoiexternals/<topic>.toml.tmpl` with `["<target path>"]`, `type` (`archive`, `file`, `git-repo`), `url`, `refreshPeriod = "168h"`, optional `exact`, `stripComponents`, `include`; wrap OS- or GUI-specific entries in a template condition (`home/.chezmoiexternals/i3.toml.tmpl:1,18`).

## Special Directories

**`home/.chezmoidata/`:**
- Purpose: Template data; never copied to `~`; ignore rules do not affect it.
- Generated: No
- Committed: Yes

**`home/.chezmoiscripts/`:**
- Purpose: Scripts run by chezmoi; no `~/.chezmoiscripts` directory is created.
- Generated: No
- Committed: Yes

**`home/.chezmoitemplates/`:**
- Purpose: Partials available to every template; never copied to `~`.
- Generated: No
- Committed: Yes

**`home/.chezmoiexternals/`:**
- Purpose: External definitions; downloads go to chezmoi's cache and the target paths.
- Generated: No (downloaded content is not committed)
- Committed: Yes

**`home/dot_local/opt/stacks/omniroute/restore/`:**
- Purpose: Encrypted OmniRoute configuration export (`encrypted_private_config.sql.asc`, `sync/encrypted_private_{manifest.json,backup-note.txt}.asc`).
- Generated: Yes (by `omniroute-sync push`)
- Committed: Yes (ciphertext)

**`home/dot_hermes/` encrypted entries:**
- Purpose: Hermes secrets/state re-added by `hermes-sync push`.
- Generated: Partly (refreshed by `hermes-sync push`)
- Committed: Yes (ciphertext)

**VPS runtime directories (outside the repo):**
- Purpose: Service state: `~/.local/opt/stacks/omniroute/data/`, `~/.hermes/{state.db,sessions,logs,cache}`, `~/.local/share/apps/dockge`, `~/.local/share/apps/uptime-kuma`, `~/.camofox/{profiles,traces}`, Docker named volumes.
- Generated: Yes
- Committed: No (excluded by design in both sync CLIs)

**`docs/`:**
- Purpose: pt-BR documentation outside the source state.
- Generated: No
- Committed: Yes

**`.planning/`:**
- Purpose: GSD planning workspace and this codebase map.
- Generated: Yes
- Committed: No (untracked at HEAD)

**`.claude/` (repo root):**
- Purpose: Local GSD installation.
- Generated: Yes
- Committed: No (`.gitignore:2`)

---

*Structure analysis: 2026-12-10*
