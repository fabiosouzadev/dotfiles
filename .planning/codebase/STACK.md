---
last_mapped_commit: ab483ce027207e84d14b08cbf8c1d2e505e6e81c
last_mapped_at: 2026-12-10
---
# Technology Stack

**Analysis Date:** 2026-12-10

> Repository type: chezmoi source directory (dotfiles plus VPS service definitions). `.chezmoiroot` contains `home`, so everything under `home/` is chezmoi source state rendered into `~`. `README.md` and `docs/` at the root are not applied. There is no application code, no build step and no test suite in the tree.

## Languages

**Primary:**
- Go `text/template` + sprig + chezmoi template functions (chezmoi version not pinned) - all 141 `*.tmpl` files under `home/` plus the 17 extension-less partials in `home/.chezmoitemplates/`. Machine detection, feature flags and secret injection are template logic; the central file is `home/.chezmoi.yaml.tmpl`.
- Bash - 46 bootstrap scripts in `home/.chezmoiscripts/{linux,unix,darwin,termux,vps}/` (all render with `#!/usr/bin/env bash`), plus `home/dot_local/bin/executable_hermes-sync` (337 lines), `home/dot_local/bin/executable_omniroute-sync` (1671 lines), `home/dot_screenlayout/executable_*.sh*` and `home/private_dot_config/i3/scripts/executable_literal_empty_workspace`. Scripts include `home/.chezmoitemplates/common/script_helper`, which sets `set -euo pipefail` and defines `info`/`warn`/`error`/`success`.
- Zsh - interactive shell. `home/dot_zshrc.tmpl:7-11` sources `~/.zshrc.d/*.zsh` in lexical order; 19 modules in `home/dot_zshrc.d/*.zsh.tmpl` plus 4 GPG-encrypted modules `home/dot_zshrc.d/encrypted_*.zsh.asc`.

**Secondary:**
- PowerShell - 4 Windows scripts in `home/.chezmoiscripts/windows/*.ps1.tmpl` (winget, Scoop, glab, IntelliJ IDEA); they use `$ErrorActionPreference = 'Stop'`.
- POSIX sh / SQL - `home/dot_local/opt/stacks/openknowledge/entrypoint.sh` (container entrypoint) and `home/dot_local/opt/stacks/postgres/init-databases.sh` (bash + SQL through `psql`).
- Python 3 (embedded heredocs, stdlib `json`/`sqlite3`) - inside `home/dot_local/bin/executable_hermes-sync` (lines 78-112 and 118+) and `home/dot_local/bin/executable_omniroute-sync` (`require_cmd python3` at lines 634 and 826). `python3` must exist on the VPS.
- Docker Compose YAML - 14 files: 13 stacks in `home/dot_local/opt/stacks/*/compose.yaml.tmpl` plus `home/dot_local/opt/dockge/compose.yaml.tmpl`. Dockerfiles: `home/dot_local/opt/stacks/openknowledge/Dockerfile`, `home/dot_local/opt/stacks/omniroute/Dockerfile`.
- Caddyfile - `home/dot_local/opt/stacks/caddy/Caddyfile.tmpl`; unused snippet `home/.chezmoitemplates/common/caddyfile_hermes`.
- Data and config formats - YAML/JSON/TOML in `home/.chezmoidata/` and `home/.chezmoiexternals/`; Lua (`home/private_dot_config/wezterm/wezterm.lua.tmpl`); KDL (9 niri files under `home/private_dot_config/niri/`); systemd units; INI; Firefox `user.js` (Betterfox v146, `home/private_dot_mozilla/private_firefox/*/user.js.tmpl`).

## Runtime

**Environment:**
- chezmoi (Go binary) renders templates and runs scripts. No `home/.chezmoiversion` pins a minimum, but the layout needs a chezmoi 2.x that supports `.chezmoiroot`, `.chezmoidata/` directories, `.chezmoiexternals/` directories and `.chezmoiscripts/`.
- GnuPG is required to render anything that reads an `encrypted_*.asc` file. `home/.chezmoi.yaml.tmpl:290-296` sets `encryption: gpg`, one `recipient` and `args: [--quiet]`. chezmoi calls `gpg` from `PATH` because no `gpg.command` is set. The data value `.gpg.program` (`home/.chezmoi.yaml.tmpl:205-213`) is consumed only by `home/private_dot_config/git/config.tmpl:40-41`. It resolves to Scoop's `gpg.exe` on Windows, plain `gpg` on the Itau workstation, and `lookPath gpg|gpg2` elsewhere.
- mise is the polyglot runtime manager. `home/.chezmoiscripts/unix/run_once_after_503-install-mise.sh.tmpl` installs it with `curl https://mise.run | sh` (line 24), then runs `mise install -y` (line 49). Global tools live in `home/private_dot_config/mise/config.toml.tmpl`:
  - `node` = `latest` + `lts`; `npm:typescript`, `npm:eslint`, `npm:jest`, `npm:npx`, `npm:prettier` = `latest`; `npm:@inkeep/open-knowledge` = `latest` (with `trust_policy_excludes = ["encodeurl@2.0.2"]`)
  - `java` = `latest` + `21`; `go` = `latest` + `1.25.1`; `python` = `latest`; `uv` = `latest`
  - `[settings]`: `experimental = true`, `idiomatic_version_file_enable_tools = ['java', 'node', 'python']`, `trusted_config_paths` = `~/Workspaces/{Personal,Work,Others}`
- Docker Engine + Compose v2 run every VPS stack. The repo does not install Docker on Ubuntu: Docker packages exist only in the Arch devops list (`home/.chezmoidata/linux/packages/archlinux.yaml:70-87`).
- Container runtimes:
  - OpenKnowledge builds on `node:24-slim` (`home/dot_local/opt/stacks/openknowledge/Dockerfile:1`).
  - OmniRoute uses the `*-web-bun` image.
  - The native unit `home/private_dot_config/private_systemd/private_user/omniroute.service.tmpl:12` runs OmniRoute on mise's Node LTS. No script enables it.

**Package Manager:**
- Arch-based Linux (EndeavourOS/CachyOS only): `pacman` + `paru`/`yay` for AUR.
  - Data: `home/.chezmoidata/linux/packages/archlinux.yaml`.
  - Scripts: `home/.chezmoiscripts/linux/run_onchange_before_201-install-arch-packages.sh.tmpl`, `run_once_before_214-install-devops.sh.tmpl`, `run_once_before_215-install-virtualisation.sh.tmpl`.
  - `paru` is built from AUR on EndeavourOS by `run_once_before_199-install-paru.sh.tmpl`.
- Ubuntu: `apt` + PPAs + signed vendor `.sources` + direct `.deb` URLs.
  - Data: `home/.chezmoidata/linux/packages/ubuntu.json`, with skip lists in `ubuntu-gui.json`.
  - Script: `home/.chezmoiscripts/linux/run_onchange_before_202-install-ubuntu-packages.sh.tmpl`. On the VPS only the non-GUI apt list is installed; PPAs, sources and debs are skipped from line 33.
- macOS: MacPorts 2.9.3 built from source (`home/.chezmoiscripts/darwin/run_onchange_after_501-install-darwin-packages-macports.sh.tmpl:12-13`) plus Homebrew.
  - Homebrew runs `brew bundle` on `~/.config/homebrew/Brewfile` and `Caskfile`, rendered from `home/private_dot_config/homebrew/*.tmpl`.
  - The `Masfile` line is commented in `run_onchange_after_502-install-darwin-packages-homebrew.sh.tmpl:18`.
  - Data: `home/.chezmoidata/darwin/packages.toml`.
- Windows: `winget` + Scoop (buckets `main`, `extras`, `versions`, `nerd-fonts`).
  - Data: `home/.chezmoidata/windows/packages.yaml`.
  - Scripts embed `{{ ... | toJson | sha256sum }}` at line 4 so they re-run when the lists change.
- Termux: `pkg`, using the hard-coded list in `home/.chezmoiscripts/termux/run_once_before_099-termux-base-packages.sh.tmpl:13-23`. `termux.install.*` in `home/.chezmoidata/termux/data.yaml` is not read by any template.
- Nix (Determinate Systems installer) + `devenv`: `home/.chezmoiscripts/linux/run_once_before_207-install-nix.sh.tmpl:16-28`, skipped on Zup and on the VPS.
- Language-level installers:
  - `npm install -g` for AI CLIs (`home/.chezmoidata/ai_tools.yaml` via `home/.chezmoiscripts/unix/run_once_after_590-install-ai-tools.sh.tmpl`).
  - `uv tool install` for Spec Kit (`unix/run_once_after_521-install-speckit-github-cli.sh.tmpl:11`).
  - zinit `from"gh-r"` release binaries (`home/dot_zshrc.d/101-zinit-plugins.zsh.tmpl:14-36`).
- Lockfile: missing. No manager has a lockfile, and most versions float (`latest`, `nightly`, git HEAD). Explicit pins are listed under Key Dependencies.

## Frameworks

**Core:**
- chezmoi source-state engine:
  - Attributes in use: `dot_`, `private_`, `executable_`, `encrypted_`, `empty_`, `readonly_`, `literal_`, `.tmpl`.
  - Script order: `run_onchange_before_*` → `run_once_before_*` → files → `run_once_after_*` / `run_onchange_after_*`.
  - `home/.chezmoi.yaml.tmpl` is the config template. Environment detection produces `settings`, `dirs`, `features`, `gpg` and `pager` (lines 250-284). It also sets `edit.command: nvim` (287-288) and `diff.format: git` + `diff.pager: delta` (297-299).
  - `home/.chezmoidata/` holds static data merged into the template data. Every file loads on every machine, including the `darwin/`, `windows/`, `termux/` and `vps/` subfolders.
  - `home/.chezmoiexternals/*.toml.tmpl` pulls upstream archives and git repos with `refreshPeriod = "168h"`.
  - `home/.chezmoiscripts/<platform>/` holds the bootstrap scripts, numbered by range: 099-199 base system, 200-299 packages/core tools, 500-599 runtimes/tools, 600-699 post-config.
  - `home/.chezmoitemplates/` holds guard partials (`common/`, `linux/`, `darwin/`, `windows/`, `workplace/`) that render `exit 0` when their condition fails.
  - `home/.chezmoiignore.tmpl` filters targets per OS, profile and workplace.
- Docker Compose orchestrates the VPS services; Dockge (`louislam/dockge:1`) is a web UI over `~/.local/opt/stacks`.
- zinit is the zsh plugin manager (`home/dot_zshrc.d/100-install-zinit.zsh.tmpl`); TPM is the tmux plugin manager (`home/.chezmoiexternals/tmux.toml.tmpl`).

**Testing:**
- Not detected in the tree. There is no test runner, no shellcheck config and no CI workflow.
- `README.md:218-221` and `docs/convencoes-e-testes.md:168-263` document `ci/*.sh` and `.forgejo/workflows/validate.yml`. Those paths do not exist in the working tree; they exist in git history at `ab483ce^`.
- Manual validation (`README.md:212-217`): `chezmoi execute-template < file.tmpl`, `chezmoi data`, `chezmoi apply --dry-run --verbose`, `chezmoi state delete-bucket --bucket=scriptState`. For stacks, run `docker compose -f <compose.yaml> config -q` on the rendered files.

**Build/Dev:**
- There is no build system.
- Editor: Neovim. It is built from source by `home/.chezmoiscripts/linux/run_once_before_223-compile-nvim.tmpl:88-94`; managed machines get the nightly release instead (line 18). Diff pager: `delta`.
- Image builds:
  - `home/dot_local/opt/stacks/openknowledge/Dockerfile` is used through `build:` in its compose file.
  - `home/dot_local/opt/stacks/omniroute/Dockerfile` (base `diegosouzapw/omniroute:3.8.49-web` + `@qoder-ai/qodercli`) is not referenced: `omniroute/compose.yaml.tmpl:3` uses a prebuilt `image:`.

## Key Dependencies

**Critical:**
- chezmoi + GnuPG + the private key of the configured recipient. Without the key, every template that calls `include ... | decrypt` fails. The repo has 44 `encrypted_*.asc` files, all ASCII-armored PGP messages; none use age.
- git, curl, jq - every installer path. `jq` has a pinned fallback (jq 1.8.2 with a per-arch SHA-256 check) in `home/.chezmoitemplates/common/script_release_helpers:25-131`.
- `home/.chezmoitemplates/common/script_release_helpers` provides:
  - `github_latest_tag OWNER/REPO` (GitHub REST, optional `GITHUB_TOKEN` header, lines 136-181)
  - `gitlab_latest_tag PROJECT_ID` (lines 186-222)
  - These are used by the lazygit, atuin, glab and Ollama installers. Include this partial right after `common/script_helper` for any new "latest release" lookup, instead of `curl | grep`.
- OmniRoute is the single LLM gateway for every AI client (see `INTEGRATIONS.md`).
- mise provides the Node/Python/Java/Go/uv runtimes used by the AI CLIs, by agent hooks (`/home/fabio.souza/.local/share/mise/shims/node` in `home/dot_claude/settings.json.tmpl` and `home/dot_qwen/settings.json.tmpl`) and by the native OmniRoute unit.

**Infrastructure:**
- VPS container images (the compose files are authoritative; `docs/stack-e-integracoes.md:160-174` lists older tags):

| Stack | Image | File |
|-------|-------|------|
| caddy | `caddy:alpine` | `home/dot_local/opt/stacks/caddy/compose.yaml.tmpl:33` |
| camofox | `ghcr.io/jo-inc/camofox-browser:1.19.0` | `home/dot_local/opt/stacks/camofox/compose.yaml.tmpl:3` |
| hermes | `nousresearch/hermes-agent:v0.23.6` | `home/dot_local/opt/stacks/hermes/compose.yaml.tmpl:3` |
| hindsight | `ghcr.io/vectorize-io/hindsight:1.2.3` | `home/dot_local/opt/stacks/hindsight/compose.yaml.tmpl:3` |
| ollama | `ollama/ollama:latest` | `home/dot_local/opt/stacks/ollama/compose.yaml.tmpl:3` |
| omniroute | `ghcr.io/cheaper-inference/omniroute:3.8.55-web-bun` | `home/dot_local/opt/stacks/omniroute/compose.yaml.tmpl:3` |
| openknowledge | local build `openknowledge:latest` (`node:24-slim` + `npm install -g @inkeep/open-knowledge`) | `home/dot_local/opt/stacks/openknowledge/compose.yaml.tmpl:4-8` |
| openwebui | `ghcr.io/open-webui/open-webui:v0.14.0` | `home/dot_local/opt/stacks/openwebui/compose.yaml.tmpl:3` |
| postgres | `pgvector/pgvector:pg18` | `home/dot_local/opt/stacks/postgres/compose.yaml.tmpl:4` |
| qdrant | `qdrant/qdrant:v1.20` | `home/dot_local/opt/stacks/qdrant/compose.yaml.tmpl:3` |
| redis | `redis:8.6.5-alpine` | `home/dot_local/opt/stacks/redis/compose.yaml.tmpl:3` |
| synapse | `ghcr.io/element-hq/synapse:sha-78f7dba` | `home/dot_local/opt/stacks/synapse/compose.yaml.tmpl:3` |
| uptime-kuma | `louislam/uptime-kuma:2` | `home/dot_local/opt/stacks/uptime-kuma/compose.yaml.tmpl:3` |
| dockge | `louislam/dockge:1` | `home/dot_local/opt/dockge/compose.yaml.tmpl:3` |

- Other explicit pins:
  - IntelliJ IDEA CE `2025.3.1.1` (`home/.chezmoidata/idea.yaml:10`; `install.linux/darwin: true`, `install.windows: false`)
  - delta `0.19.2` generic-Linux fallback (`home/.chezmoiscripts/linux/run_once_after_527-install-delta.sh.tmpl:35`)
  - tree-sitter `v0.25.10` on managed machines (`home/.chezmoiscripts/linux/run_once_before_223-compile-nvim.tmpl:23`)
  - catppuccin/tmux `v2.1.3` (`home/private_dot_config/tmux/tmux.conf.tmpl:165`)
  - MCP package `@ai-stack-fn7/mcp-servers@0.1.26` (`home/AppData/Roaming/devin/mcp_config.json.tmpl:38`)
  - Ubuntu `.deb` pins in `home/.chezmoidata/linux/packages/ubuntu.json:194-227`: dbeaver-ce 25.3.4, draw.io 29.3.6, ente-auth 4.4.15, fd 10.3.0, kiro-ide 0.10.78, obsidian 1.11.7. vesktop and yazi track latest/nightly.
- Declared but unused data:
  - `home/.chezmoidata/omniroute.yaml` (`version: "3.8.46"`, `method: "source"`) is read by no template; the effective VPS version is the image tag.
  - `fonts.darwin`/`fonts.windows` are unused.
  - `features.hermes.dashboard.enabled` is unused.
  - `termux.install.*`/`termux.paths.*` are unused.
- AI CLIs (`home/.chezmoidata/ai_tools.yaml`, `feature_flag` in parentheses; installer `unix/run_once_after_590-install-ai-tools.sh.tmpl`, which exits on the VPS and in ephemeral environments):
  - npm (harness): `opencode-ai`, `@github/copilot@prerelease`, `@qwen-code/qwen-code`, `@kilocode/cli`, `@sourcegraph/amp@latest`, `@openai/codex@latest`, `@gitlawb/openclaude@latest`, `freebuff`.
  - npm (spec_tools): `@fission-ai/openspec@latest`, `@opengsd/gsd-core@latest --force --all --global`.
  - npm (harness_tools): `@vectorize-io/hindsight-coding-agents install all`.
  - `curl | shell` (harness): aider, claude, kiro, bobibm (`block_on_workplace: Zup`), kimchi, antigravity cli, pi.
  - `curl | shell`, other flags: beads (spec_tools), herdr (multiplexer), composio (`composio.install`, which needs `features.hermes.enabled` + `features.hermes.composio.enabled` and a non-VPS host).
  - git clone into `~/.local/src/`: deepseek-harness (harness).
  - Separate scripts: Cursor CLI (`unix/run_once_after_524-install-cursor-cli.sh.tmpl`, flag `features.ai.coding_assistants`) and Spec Kit `specify-cli` (`unix/run_once_after_521-install-speckit-github-cli.sh.tmpl`, flag `features.ai.spec_tools`).
- Shell and CLI toolchain:
  - zinit plugins: fast-syntax-highlighting, zsh-autosuggestions, zsh-completions, history-search-multi-word, wakatime-zsh-plugin.
  - starship, eza, ripgrep, fd and bat come from GitHub releases via zinit.
  - zsh-vi-mode is git-cloned (`home/dot_zshrc.d/190-zsh-vi-mode.zsh.tmpl:8`); fzf is git-cloned too (`home/.chezmoiscripts/linux/run_once_before_206-install-fzf.sh.tmpl:23`).
  - Also: atuin, zoxide, direnv, lazygit, glab, gh (`github-cli`), delta, yazi.
  - tmux plugins via TPM: yank, resurrect, continuum, tmux-wakatime.
- Desktop stack (non-VPS):
  - i3 (polybar, rofi, picom, dunst, greenclip) and niri (noctalia-shell, waybar, fuzzel, mako, swaylock), from `home/.chezmoidata/linux/linux.wm.json` via `home/.chezmoiscripts/linux/run_once_before_216-install-wm.sh.tmpl`.
  - Hyprland config exists (`home/private_dot_config/hypr/hyprland.conf` plus a stray `.save` copy) but no install path references it.
  - Terminals: kitty, wezterm, ghostty.
  - 21 Nerd Font families (`home/.chezmoidata/linux/fonts.yaml`).

## Configuration

**Environment:**
- Detection in `home/.chezmoi.yaml.tmpl`:
  - Profile:
    - `personal` is the default (lines 50-53).
    - It becomes `work` when the hostname matches one of two managed-machine heuristics (lines 55-60, which also set `workplace` to `Zup` or `Itau`).
    - It becomes `vps` on Linux when any of these hold (lines 113-127): the hostname starts with `instance-`, the hostname contains `vps` or `vnic`, `CHEZMOI_VPS` is set, or the host is Ubuntu with user `ubuntu`, an SSH session and no GUI.
  - Flags:
    - `ephemeral`: CI variables, Codespaces, Gitpod, Replit, devcontainer (lines 17-36, 133).
    - `headless` (136), `interactive` (139), `wsl` (63), `termux` (`TERMUX_VERSION`, 130).
    - Container heuristics (66-80).
    - `osid` = `linux-<distro>`, `darwin` or `windows` (143-146).
    - Hardware hints `linuxonmac`, `dell3530`, `dell3520` (149-151).
  - Computed `features` (lines 180-195): `sudo`, `systemd` and `runtime.background_services` (all false on managed machines), `kernels.install: false`, `rtl8821ce`, `i3`/`niri` (off on the VPS), `ollama.install: false` + `ollama.mode` (`root` or `user`).
- Env overrides read at render time: `CHEZMOI_PROFILE`, `CHEZMOI_VPS`, `CHEZMOI_FORCE_GUI`, `CHEZMOI_FORCE_HEADLESS`, `CHEZMOI_SKIP_SHELL_PROBES`.
- Static data in `home/.chezmoidata/`, deep-merged with the config `data`:
  - `ai_tools.yaml` - `features.ai.{coding_assistants,harness,harness_tools,spec_tools,multiplexer}` (all `true`) plus the tool lists.
  - `vps/features.yaml` - `features.dockge.install`, `features.tailscale.enabled`, `features.hermes.{enabled,dashboard.enabled,agentmemory.enabled,camofox.enabled,composio.enabled}`. It loads on every machine, so VPS-only work must also use `{{ template "workplace/script_is_vps" . }}`.
  - `ollama.yaml` (`features.ollama.*`), `idea.yaml` (`features.idea.*`), `repos.json` (`features.repos.*` + clone lists), `termux/data.yaml` (only `termux.ssh.*` is used), and the per-OS package and font lists.
- Rules to follow:
  - Gate by feature flag first, then by a guard partial (`common/script_is_not_ephemeral`, `linux/script_linux_only`, `linux/script_ubuntu_only`, `linux/script_arch_based_only`, `workplace/script_is_vps`, ...).
  - Build paths from `.chezmoi.homeDir` / `.dirs.*`, never absolute. Current violations:
    - `/home/fabio.souza/...` in `home/dot_claude/settings.json.tmpl`, `home/dot_qwen/settings.json.tmpl`, `home/dot_codex/private_config.toml.tmpl` and `home/private_dot_config/opencode/opencode.json.tmpl:11`
    - `/home/ubuntu/...` in `home/dot_local/opt/stacks/uptime-kuma/compose.yaml.tmpl:7` and `home/dot_local/opt/dockge/compose.yaml.tmpl:24`
    - a Windows user path in `home/AppData/Roaming/devin/mcp_config.json.tmpl:9`
  - Missing keys are fatal (chezmoi renders with `missingkey=error`), so use `hasKey` or `dig` for optional keys. `home/.chezmoitemplates/common/caddyfile_hermes` references a nonexistent `.features.ai.hermes.*`; do not include it as is.
  - Script numbering ranges and guards are described in `README.md:94-144`.

**Build:**
- No build configuration. Repo-level files:
  - `.chezmoiroot` contains `home`.
  - `.gitattributes` sets `* text=auto eol=lf`. Keep LF everywhere; Windows checkouts must not convert line endings.
  - `.gitignore` lists only `.claude/` (the local GSD install).
- Re-run triggers:
  - `run_onchange_` scripts re-run when their rendered content changes.
  - To force `run_once_` scripts, run `chezmoi state delete-bucket --bucket=scriptState`.
  - Externals refresh every 168h.

## Platform Requirements

**Development:**
- Supported targets, from guards and ignore rules:
  - Arch-based desktops: EndeavourOS and CachyOS only. `home/.chezmoitemplates/linux/script_arch_based_only` deliberately exits on pure Arch (`linux-arch`).
  - Ubuntu desktop, and the Zup machine. Zup is detected by hostname; on Windows, `home/private_dot_config/wezterm/wezterm.lua.tmpl:5-8` opens the `WSL:Zupwsl.tar` domain, which is consistent with a WSL Ubuntu environment.
  - macOS: Homebrew + MacPorts; `home/dot_zprofile.tmpl` adds `/opt/local/bin`.
  - Windows (winget/Scoop):
    - zsh, `.bashrc` and `unix/` scripts are ignored (`home/.chezmoiignore.tmpl:25-30`).
    - The Itau workstation ignores almost everything (`home/.chezmoiignore.tmpl:138-185`). It still renders git config, SSH keys, `~/.keys`, Hermes/Hindsight/Camofox files, WakaTime and `AppData/`.
  - Termux (Android): minimal profile in `home/dot_zshrc.d/termux.zsh.tmpl`, setup scripts in `home/.chezmoiscripts/termux/`.
  - Hosts whose name contains `omarchy` are excluded from almost everything (`home/.chezmoiignore.tmpl:90-135`).
- Prerequisites (`README.md:46-53`):
  - `git`, `chezmoi`, a Nerd Font.
  - `gpg` with the recipient's private key. On Windows install it with `scoop install gnupg`, which matches the path at `home/.chezmoi.yaml.tmpl:207`.
  - Linux scripts assume `sudo`; managed machines turn it off through `features.sudo.enabled`.
- Bootstrap and update:
  - `sh -c "$(curl -fsLS get.chezmoi.io)" -- -b "$HOME/.local/bin" init --apply fabiosouzadev` (`README.md:20`).
  - Then `chezmoi update` / `chezmoi diff`.

**Production:**
- Oracle Cloud VPS running Ubuntu as user `ubuntu` (profile `vps`). The evidence is the `instance-*` hostname rule, the Oracle VCN note in `home/.chezmoiscripts/vps/run_once_after_530-install-caddy.sh.tmpl:35` and the `ssh-key-oracle-dev-2` key.
- The Ubuntu release and CPU architecture are not declared anywhere in the repo. The Ollama user-mode installer downloads only `ollama-linux-amd64` (`home/.chezmoiscripts/linux/run_once_after_504-install-ollama.sh.tmpl:45`; not used on the VPS).
- Not automated by the repo (do these by hand):
  - Install Docker Engine + Compose v2.
  - Create the external `edge-network`. The comment in `home/dot_local/opt/stacks/caddy/compose.yaml.tmpl:8` says `edge`, but the stacks use `edge-network`.
  - Bring stacks up in network-dependency order: postgres → hindsight and synapse; redis + qdrant → omniroute; camofox + hindsight + openknowledge → hermes; omniroute → openwebui.
  - Open 80/443 in UFW (done by `vps/run_once_after_530-install-caddy.sh.tmpl:26-32`) and in the Oracle VCN Security List (manual, line 35).
  - Keep DNS current for the dynamic-DNS hostnames.
  - Install the GPG private key on the VPS.
- VPS scripts in `home/.chezmoiscripts/vps/`:
  - Dockge (`505`)
  - native Caddy via the Cloudsmith apt repo (`530`)
  - agentmemory via npm + a `systemctl --user` unit (`531`)
  - Camofox via npm + a `systemctl --user` unit (`532`)
  - The `agentmemory.service` and `camofox.service` units are not in the repo; `enable --now ... || true` hides the failure.

---

*Stack analysis: 2026-12-10*
