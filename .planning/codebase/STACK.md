---
last_mapped_commit: 03c540a4562c5dfb137d0506d41f080e78b910d4
last_mapped_at: 2026-12-04
---
# Technology Stack

**Analysis Date:** 2026-12-04

This is a chezmoi dotfiles repository, not an application. It holds templates, data files, bootstrap scripts and the VPS Docker Compose stacks. `.chezmoiroot` points chezmoi at `home/`; `ci/`, `docs/`, `.forgejo/` and `.planning/` sit outside the source state and are never applied. The pt-BR user doc `docs/stack-e-integracoes.md` covers the same ground but lags behind in places (Hermes tag `v0.23.3`, Hermes MCP/platform list, "no CI", "no Lua", Ollama install flag); trust this file and the code over it.

## Languages

**Primary:**
- Go `text/template` + sprig (the chezmoi template engine) - every `*.tmpl` under `home/`. All detection, gating and secret injection live here: `home/.chezmoi.yaml.tmpl` (environment detection → config `data:`), `home/.chezmoiignore.tmpl` (per-profile exclusions), `home/.chezmoitemplates/` (shared guards/helpers pulled in with `{{ template "<dir>/<name>" . }}`). Secrets enter templates only through `{{ include (joinPath .chezmoi.sourceDir …) | decrypt | trim }}`.
- Bash - every Unix bootstrap script `home/.chezmoiscripts/{linux,unix,darwin,termux,vps}/*.sh.tmpl` (shebang `#!/usr/bin/env bash`; `common/script_helper` adds `set -euo pipefail` and `info`/`warn`/`error`/`success`), the host tools `home/dot_local/bin/executable_hermes-sync` and `home/dot_local/bin/executable_omniroute-sync`, all CI scripts `ci/*.sh`, and `home/dot_local/opt/stacks/postgres/init-databases.sh`.
- Zsh - the interactive shell: `home/dot_zshrc.tmpl` sources every `~/.zshrc.d/*.zsh`, built from 19 plaintext modules `home/dot_zshrc.d/*.zsh.tmpl` and 4 encrypted ones `home/dot_zshrc.d/encrypted_{300,403,404,405}-*.zsh.asc`. `home/dot_bashrc` is a stock bashrc that does not load the zsh modules.
- YAML / JSON / TOML - template data in `home/.chezmoidata/**`, externals in `home/.chezmoiexternals/*.toml.tmpl`, CI fixtures in `ci/profiles/*.yaml`, and most app configs.

**Secondary:**
- PowerShell - Windows bootstrap `home/.chezmoiscripts/windows/*.ps1.tmpl` (winget, Scoop, glab, IntelliJ).
- Docker Compose YAML + Dockerfile - `home/dot_local/opt/stacks/*/compose.yaml.tmpl` (13 stacks), `home/dot_local/opt/dockge/compose.yaml.tmpl`; Dockerfiles `home/dot_local/opt/stacks/openknowledge/Dockerfile` (used) and `home/dot_local/opt/stacks/omniroute/Dockerfile` (orphan, see Key Dependencies).
- Caddyfile - `home/dot_local/opt/stacks/caddy/Caddyfile.tmpl` (live). `home/.chezmoitemplates/common/caddyfile_hermes` is an orphan `define` with no caller that still reads the removed `features.ai.hermes.dashboard.*` keys.
- Python 3 (embedded only) - `python3 - <<PY` heredocs using `sqlite3` inside `executable_hermes-sync` and `executable_omniroute-sync`; snippets in `home/dot_hermes/skills/devops/linkedin-camofox-cookie-import/SKILL.md.tmpl`. No `.py` files are tracked.
- POSIX sh - `home/dot_local/opt/stacks/openknowledge/entrypoint.sh`.
- Lua - `home/private_dot_config/wezterm/wezterm.lua.tmpl` only. The Neovim config is a separate repo (`fabiosouzadev/neovim`) cloned into `~/.config/nvim` by `home/.chezmoiscripts/unix/run_onchange_after_605-clone-my-repos.sh.tmpl`.
- KDL - niri compositor config `home/private_dot_config/niri/config.kdl` and `home/private_dot_config/niri/cfg/*.kdl`.
- Ruby DSL - Homebrew Bundle files `home/private_dot_config/homebrew/{Brewfile,Caskfile,Masfile}.tmpl`, rendered from `home/.chezmoidata/darwin/packages.toml`.
- JavaScript (prefs only) - Firefox `user.js` in `home/private_dot_mozilla/private_firefox/*/user.js.tmpl`.
- SQL - inline in `init-databases.sh`; the OmniRoute state dump is the encrypted `home/dot_local/opt/stacks/omniroute/restore/encrypted_private_config.sql.asc`.
- XML / INI - `home/dot_m2/settings.xml.tmpl`, `home/private_dot_wakatime.cfg.tmpl`, `home/dot_aws/private_config.tmpl`.

**Referenced but not versioned:**
- JavaScript hooks installed by npm packages and referenced by absolute path: GSD hooks `~/.claude/hooks/gsd-*.js` / `~/.qwen/hooks/gsd-*.js` and Hindsight hooks `~/.hindsight/coding-agents/dist/*.js` (from `home/dot_claude/settings.json.tmpl`, `home/dot_qwen/settings.json.tmpl`). `.gitignore` excludes the local `.claude/` GSD install; `.gsd/` is local GSD state ignored by its own `.gitignore` (`*`).

## Runtime

**Environment:**
- chezmoi - required on every machine. Bootstrap per `README.md` (`get.chezmoi.io` into `~/.local/bin`, `pacman -S chezmoi`, or `winget install twpayne.chezmoi`). No `.chezmoiversion` minimum is declared. CI pins v2.74.2 in `ci/bootstrap-tools.sh`.
- mise - installed by `home/.chezmoiscripts/unix/run_once_after_503-install-mise.sh.tmpl` with `curl https://mise.run | sh` (unpinned; it runs `mise implode -y` on an existing install first), then `mise install -y` from `home/private_dot_config/mise/config.toml.tmpl`:
  - `node` `latest` + `lts`; npm tools `typescript`, `eslint`, `jest`, `npx`, `prettier`, `@inkeep/open-knowledge` (with `trust_policy_excludes = ["encodeurl@2.0.2"]`)
  - `java` `latest` + `21`; `go` `latest` + `1.25.1`; `python` `latest`; `uv` `latest`
  - `[settings]`: `experimental = true`, `idiomatic_version_file_enable_tools = ['java', 'node', 'python']`, `trusted_config_paths` = `~/Workspaces/{Personal,Work,Others}`
  - Scripts that need node/npm include `{{ template "common/script_eval_mise" . }}` (`mise activate zsh --shims`). Interactive shells activate mise from `home/dot_zshrc.d/101-zinit-plugins.zsh.tmpl`.
- Docker Engine + Compose v2 (VPS) - every stack and `home/.chezmoiscripts/vps/run_once_after_505-install-dockge.sh.tmpl` (`docker compose up -d`) depend on it, but no script installs Docker on Ubuntu. Only the Arch-only `home/.chezmoiscripts/linux/run_once_before_214-install-devops.sh.tmpl` installs docker/podman/nerdctl. Treat Docker on the VPS as a manual prerequisite.
- systemd user units - `home/private_dot_config/private_systemd/private_user/omniroute.service.tmpl` (runs a source checkout `~/.local/src/OmniRoute/bin/omniroute.mjs serve` with mise's Node LTS, `EnvironmentFile=~/.omniroute/.env`) and `hermes-dashboard.service.tmpl` (`%h/.local/bin/hermes dashboard --port 9119 --host 0.0.0.0 --isolated`). They are deployed on Linux (including the VPS) but no script enables them and nothing clones or builds OmniRoute from source; on the VPS both services run as containers instead.

**Package Manager:**

| Platform | Manager | Data | Script |
|----------|---------|------|--------|
| Arch-based (EndeavourOS, CachyOS) | pacman + paru or yay (AUR) | `home/.chezmoidata/linux/packages/archlinux.yaml`, `home/.chezmoidata/linux/linux.wm.json`, `home/.chezmoidata/linux/kernels.yaml` | `home/.chezmoiscripts/linux/run_onchange_before_201-install-arch-packages.sh.tmpl`; `run_once_before_199-install-paru.sh.tmpl` (paru only on EndeavourOS); `214-install-devops`, `215-install-virtualisation`, `216-install-wm` |
| Ubuntu (desktop, WSL, VPS) | apt + PPAs + third-party apt sources + pinned `.deb` URLs | `home/.chezmoidata/linux/packages/ubuntu.json`, `home/.chezmoidata/linux/packages/ubuntu-gui.json` | `home/.chezmoiscripts/linux/run_onchange_before_202-install-ubuntu-packages.sh.tmpl` |
| macOS | MacPorts + Homebrew Bundle | `home/.chezmoidata/darwin/packages.toml` | `home/.chezmoiscripts/darwin/run_onchange_after_501-install-darwin-packages-macports.sh.tmpl`, `run_onchange_after_502-install-darwin-packages-homebrew.sh.tmpl` |
| Windows | winget + Scoop (buckets `main`, `extras`, `versions`, `nerd-fonts`) | `home/.chezmoidata/windows/packages.yaml` | `home/.chezmoiscripts/windows/run_onchange_before_201-install-winget-packages.ps1.tmpl`, `run_onchange_before_202-install-scoop-packages.ps1.tmpl` |
| Termux (Android) | `pkg` | `home/.chezmoidata/termux/data.yaml` | `home/.chezmoiscripts/termux/run_once_before_099-termux-base-packages.sh.tmpl` |
| Linux desktop (optional) | Nix (Determinate Systems installer) + devenv | - | `home/.chezmoiscripts/linux/run_once_before_207-install-nix.sh.tmpl` (skipped on VPS and Zup) |
| Global npm | `npm install -g` via mise Node | `home/.chezmoidata/ai_tools.yaml` | `home/.chezmoiscripts/unix/run_once_after_590-install-ai-tools.sh.tmpl` |
| Python CLIs | `uv tool install` | - | `home/.chezmoiscripts/unix/run_once_after_521-install-speckit-github-cli.sh.tmpl` |

- Lockfile: missing. Nothing is locked; most versions float (`latest`, `@latest`, `curl | sh` installers, `releases/latest`). The pins that do exist are listed under Key Dependencies.
- `run_onchange_` scripts embed a hash of their data (e.g. `# Hash: {{ .packages.windows.winget | toJson | sha256sum }}`), so editing a package list re-runs the script. `run_once_` scripts re-run only when their rendered content changes.

## Frameworks

**Core:**
- chezmoi - dotfile engine: source state `home/`, `dot_`/`private_`/`executable_`/`encrypted_` attributes, `run_once_`/`run_onchange_` scripts, `.chezmoiexternals`, GPG encryption (`encryption: gpg` in `home/.chezmoi.yaml.tmpl`), `diff.pager: delta`, `edit.command: nvim`.
- zinit - zsh plugin manager, cloned by `home/dot_zshrc.d/100-install-zinit.zsh.tmpl`. `home/dot_zshrc.d/101-zinit-plugins.zsh.tmpl` loads fast-syntax-highlighting, zsh-autosuggestions, zsh-completions, history-search-multi-word, `sobolevn/wakatime-zsh-plugin`, GitHub-release binaries (`from"gh-r"`) starship, eza, ripgrep, fd and bat, and evaluates zoxide, direnv and mise in turbo mode. zsh-vi-mode is cloned by `home/dot_zshrc.d/190-zsh-vi-mode.zsh.tmpl`; atuin init waits for it (`home/dot_zshrc.d/200-atuin.zsh.tmpl`).
- Docker Compose - VPS service definitions, managed through Dockge (`louislam/dockge:1`, `DOCKGE_STACKS_DIR={{ .chezmoi.homeDir }}/.local/opt/stacks`).

**Testing:**
- No unit-test framework. Validation is the CI suite in `ci/`:
  - `ci/render.sh gate` - renders every non-encrypted `home/**/*.tmpl` with `chezmoi execute-template` for 5 fixture profiles (`ci/profiles/{linux-arch,linux-user,vps,macos,termux}.yaml`, passed with `--override-data-file`), honors the rendered `.chezmoiignore.tmpl`, replaces every `include … | decrypt` with `"ci-placeholder-secret"` (and aborts with exit 2 if `decrypt` survives), runs shellcheck `--shell=bash --severity=warning` on rendered scripts, and fails on fixture drift for the `settings`/`dirs`/`features`/`gpg` keys.
  - `ci/check-regressions.sh` (13 asserts on rendered output: A4, A5, M2, M4, B7, HW-103, HW-104, REL-04), `ci/test-release-helpers.sh` (9 hermetic cases with a fake `curl`), `ci/self-test.sh` (7 mutations in a throwaway copy must turn the gate red), `ci/compose-config.sh` (`docker compose config -q` on 14 compose files with empty `.env`).
  - There is no Windows or Itaú fixture: PowerShell scripts and the Itaú ignore block are not rendered in CI.

**Build/Dev:**
- Forgejo Actions on Codeberg - `.forgejo/workflows/validate.yml` (details in `INTEGRATIONS.md`).
- Pinned, SHA-256-verified CI tools - `ci/bootstrap-tools.sh`: chezmoi 2.74.2, shellcheck 0.11.0, jq 1.8.2, docker-compose 5.8.0 on Linux; shellcheck + jq on Windows/Git Bash (chezmoi must already be on `PATH`). `CI_FORCE_PINNED=1` forces the pinned versions over anything on `PATH`.
- Workstation build tools from package data: just, make, cmake, clang, direnv, uv, devenv (Nix).
- Source builds: Neovim in `home/.chezmoiscripts/linux/run_once_before_223-compile-nvim.tmpl` (managed machines get the nightly release plus tree-sitter v0.25.10 instead); tmux in `home/.chezmoiscripts/linux/run_once_before_224-compile-tmux.tmpl` and `home/.chezmoiscripts/darwin/run_once_before_225-compile-tmux.sh.tmpl`.

## Key Dependencies

**Critical:**
- GnuPG - decrypts all 44 tracked `encrypted_*.asc` files on apply. `home/.chezmoi.yaml.tmpl` resolves the program (`~/scoop/apps/gnupg/current/bin/gpg.exe` on Windows, plain `gpg` on the Itaú Windows machine, `gpg`/`gpg2` from `PATH` elsewhere) and sets a single `gpg.recipient` with `args: [--quiet]`. `age` and `sops` are installed as packages, but chezmoi does not use them.
- OmniRoute `ghcr.io/cheaper-inference/omniroute:3.8.54-web-bun` - the LLM gateway behind every AI client and both VPS agents (see `INTEGRATIONS.md`). Three other OmniRoute version sources exist and none of them drives the running stack: `home/.chezmoidata/omniroute.yaml` (`version: "3.8.46"`, `method: "source"`, read by no template), `home/dot_local/opt/stacks/omniroute/Dockerfile` (`FROM diegosouzapw/omniroute:3.8.49-web` + `npm install -g @qoder-ai/qodercli`, not referenced by the compose file, which has no `build:`), and the source-checkout systemd unit. Change the version by editing the `image:` tag in `home/dot_local/opt/stacks/omniroute/compose.yaml.tmpl`.
- Hindsight `ghcr.io/vectorize-io/hindsight:1.2.3` - shared agent memory. Storage is PostgreSQL + pgvector (`HINDSIGHT_API_DATABASE_BACKEND: postgresql`, `HINDSIGHT_API_VECTOR_EXTENSION: pgvector`), not Qdrant.
- Hermes Agent `nousresearch/hermes-agent:v0.23.6` - personal agent gateway on the VPS; `home/dot_hermes/config.yaml.tmpl` is the upstream example (`_config_version: 56`) with local edits.
- AI harness CLIs - declared in `home/.chezmoidata/ai_tools.yaml`, installed by `home/.chezmoiscripts/unix/run_once_after_590-install-ai-tools.sh.tmpl` (skipped on the VPS and in ephemeral environments; `block_on_workplace` skips an entry on one workplace):

| Method | Tools (feature flag) |
|--------|---------------------|
| npm (`npm install -g <package>`) | `opencode-ai`, `@github/copilot@prerelease`, `@qwen-code/qwen-code`, `@kilocode/cli`, `@sourcegraph/amp@latest`, `@openai/codex@latest`, `@gitlawb/openclaude@latest`, `freebuff` (`harness`); `@fission-ai/openspec@latest`, `@opengsd/gsd-core@latest` (`spec_tools`); `@vectorize-io/hindsight-coding-agents` (`harness_tools`) |
| `curl -fsSL <url> \| <shell>` | aider, claude, kiro, bobibm (blocked on `Zup`), kimchi, antigravity cli, pi (`harness`); beads (`spec_tools`); herdr (`multiplexer`); composio (`composio.install`) |
| `git clone` into `~/.local/src/<name>` | deepseek-harness (`harness`) |
| Separate scripts | Cursor CLI `home/.chezmoiscripts/unix/run_once_after_524-install-cursor-cli.sh.tmpl` (`features.ai.coding_assistants`); Spec Kit `specify-cli` via `uv tool install … --from git+https://github.com/github/spec-kit.git` in `run_once_after_521-install-speckit-github-cli.sh.tmpl` (`features.ai.spec_tools`) |

  - The installer appends `package` verbatim to `npm install -g`, so the rendered line is `npm install -g @vectorize-io/hindsight-coding-agents install all`: npm treats `install` and `all` as two more package names and the package's own `install all` subcommand is never invoked. The hooks and MCP entries point at `~/.hindsight/coding-agents/dist/*.js`, which is not an npm global path, so that tree has to come from the subcommand. Likewise `@opengsd/gsd-core@latest --force --all --global` hands `--force --all --global` to npm itself. Run CLI subcommands with `npx` from a dedicated entry type, not inside `package`.
  - `env` is prefixed to `curl`, not to the piped shell (`NO_MODIFY_PATH=1 curl … | sh`), so the aider installer never sees `NO_MODIFY_PATH`. For npm entries the prefix reaches npm, as intended for `OPENSPEC_NO_COMPLETIONS=1`.
  - Entries with `completions_cmd` write `~/.local/share/zsh/site-functions/_<name>`.
  - Inside the `range` loops, assign flags with `=`, never `:=` (regression M2, asserted by `ci/check-regressions.sh`).

**Infrastructure:**

VPS stacks (`home/dot_local/opt/stacks/<dir>/compose.yaml.tmpl` unless noted):

| Stack | Image / build | Role |
|-------|---------------|------|
| `caddy` | `caddy:alpine` (floating tag) | reverse proxy + automatic HTTPS; publishes 80, 443, 443/udp and 11 HTTP ports |
| `omniroute` | `ghcr.io/cheaper-inference/omniroute:3.8.54-web-bun` | LLM gateway (20128 dashboard, 20129 API, 20132 live WS) |
| `hermes` | `nousresearch/hermes-agent:v0.23.6`, `command: [gateway, run]`, 4 GB / 2 CPU limit | personal agent (8642 API, 9119 dashboard) |
| `hindsight` | `ghcr.io/vectorize-io/hindsight:1.2.3` | memory API 8888 + control plane 9999 |
| `postgres` | `pgvector/pgvector:pg18` | databases `hindsight` (with `vector`) and `synapse` |
| `qdrant` | `qdrant/qdrant:v1.20` | vector store for OmniRoute memory |
| `redis` | `redis:8.6.5-alpine` (RDB + AOF, 512 MB `allkeys-lru`) | OmniRoute quota store / cache |
| `synapse` | `ghcr.io/element-hq/synapse:sha-5e78aad` | Matrix homeserver |
| `openwebui` | `ghcr.io/open-webui/open-webui:v0.13.0` | chat UI |
| `openknowledge` | local build `openknowledge:latest` (`node:24-slim` + `npm install -g @inkeep/open-knowledge`, unpinned) | knowledge base backed by a Codeberg repo |
| `camofox` | `ghcr.io/jo-inc/camofox-browser:1.19.0`, 3 GB / 2 CPU limit | anti-detect browser automation (API + noVNC/VNC) |
| `ollama` | `ollama/ollama:latest` | local LLM server on the VPS (no Caddy route) |
| `uptime-kuma` | `louislam/uptime-kuma:2` | uptime monitoring |
| `home/dot_local/opt/dockge/compose.yaml.tmpl` | `louislam/dockge:1` (container named `dockage`) | stack manager on 5001 |

Host-level VPS installs in `home/.chezmoiscripts/vps/` (all guarded by `workplace/script_is_vps`):
- `run_once_after_530-install-caddy.sh.tmpl` - Caddy from the Cloudsmith apt repo plus `ufw allow 80/tcp, 443/tcp`. The `caddy` container is the instance wired to the services through `edge-network`; the host package and the container compete for 80/443, so keep the host `caddy.service` stopped.
- `run_once_after_531-install-agentmemory.sh.tmpl` - `npm install -g @agentmemory/agentmemory` + `systemctl --user enable --now agentmemory.service || true` (the unit is not in the repo, so the enable fails silently).
- `run_once_after_532-install-camofox.sh.tmpl` - `npm install camofox-browser@latest` in `~/camofox` + `camofox.service` (also not in the repo), in addition to the `camofox` container stack.
- `run_once_after_505-install-dockge.sh.tmpl` - `docker compose up -d` in `~/.local/opt/dockge`; the compose file comes from `home/dot_local/opt/dockge/compose.yaml.tmpl` (the script's download line is commented out).

Networking:
- Tailscale - `home/.chezmoiscripts/unix/run_once_after_556-configure-tailscale.sh.tmpl` (`features.tailscale.enabled`; skipped on Zup and in ephemeral environments) installs on Linux with `curl -fsSL https://tailscale.com/install.sh | sh` and enables `tailscaled`; on every OS it then only warns if the node is not logged in (`sudo tailscale up` is manual). Termux uses `pkg install tailscale` in `home/.chezmoiscripts/termux/run_once_after_101-termux-tailscale.sh.tmpl`; MacPorts lists `tailscale`; `ubuntu.json` declares the Tailscale apt source.

Local LLM:
- Ollama - installers `home/.chezmoiscripts/linux/run_once_after_504-install-ollama.sh.tmpl` (modes `root` with a systemd override, or `user` under `~/.local`) and `home/.chezmoiscripts/darwin/run_once_after_504-install-ollama-darwin.sh.tmpl`; version from `github_latest_tag ollama/ollama` when `features.ollama.version` is `"latest"`. `features.ollama.install` is hard-coded `false` for every machine in `home/.chezmoi.yaml.tmpl` (the old `(not $isVps)` expression is commented out), so no host installs Ollama unless the data is overridden. `home/dot_zshrc.d/311-ollama.zsh.tmpl` still exports the `OLLAMA_*` list from `home/.chezmoidata/ollama.yaml` (`OLLAMA_HOST=127.0.0.1:11434`, context 8192, one loaded model, `OLLAMA_LLM_LIBRARY=cpu`). Models (`qwen2.5-coder:0.5b`, `qwen2.5-coder:1.5b`, `gemma4:e2b`, `gemma4:e4b`) are pulled only when `features.ollama.localmodels.enabled` is true (it is `false`).

Pinned versions outside the VPS:
- IntelliJ IDEA Community `2025.3.1.1` in `home/.chezmoidata/idea.yaml` (installs on Linux and macOS; Windows off).
- `.deb` URLs in `home/.chezmoidata/linux/packages/ubuntu.json`: dbeaver-ce 25.3.4, drawio 29.3.6, ente-auth 4.4.15, fd 10.3.0, kiro-ide 0.10.78, obsidian 1.11.7 (yazi nightly and vesktop latest are unpinned).
- jq 1.8.2 fallback with per-OS/arch SHA-256 in `home/.chezmoitemplates/common/script_release_helpers`.
- Nerd Font families in `home/.chezmoidata/{linux,darwin,windows}/fonts.yaml` (21 on Linux/macOS, CascadiaCode on Windows).

Environment tooling (from package data and scripts):
- Shell/terminal: starship, atuin (sync on), fzf (git clone in `home/.chezmoiscripts/linux/run_once_before_206-install-fzf.sh.tmpl`), zoxide, direnv, eza, bat, fd, ripgrep, yazi, delta, lazygit, btop, kitty, wezterm, ghostty, tmux + tpm (external), herdr AI-agent multiplexer (`home/private_dot_config/herdr/config.toml.tmpl`, skipped on the VPS).
- Linux desktop: i3 + polybar/rofi/picom/dunst (themes as externals), niri + noctalia-shell/waybar/fuzzel/mako (Arch, from `home/.chezmoidata/linux/linux.wm.json`); `home/private_dot_config/hypr/hyprland.conf` exists with no installer.
- Containers/virtualisation (Arch): docker, docker-buildx, docker-compose, podman, podman-compose, nerdctl, distrobox, k9s, lazydocker, devpod, openlens, docksal, qemu/libvirt/virt-manager.
- Editors/IDEs: Neovim, IntelliJ IDEA Community, VS Code / VSCodium (incl. Insiders), Cursor, Antigravity (`home/private_dot_config/private_Antigravity/User/settings.json.tmpl`), Kiro IDE.

## Configuration

**Environment:**
- `home/.chezmoi.yaml.tmpl` computes data at `chezmoi init` and writes it into the config `data:` section. Re-run `chezmoi init` after changing detection logic; existing configs keep the old values.
  - `settings.*`: `vps`, `ephemeral`, `headless`, `interactive`, `ci`, `codespaces`, `devContainer`, `gitpod`, `replit`, `inContainer`, `ssh`, `tty`, `guiAvailable`, `wsl`, `termux`, `hostname`, `osid` (`linux-<distro id>`, `darwin`, `windows`, `android`), `linuxonmac`, `ismanaged`, `profile`, `dell3530`, `dell3520`, `username`, `workplace`.
  - `dirs.*` (`local`, `src`, `bin`, `workspaces.{prefix,personal,others,work,zup}`), `features.*` (below), `gpg.program`, and `pager` (`less -R` on Windows, `delta` elsewhere; no template reads `.pager`, and `diff.pager` stays hard-coded `delta`).
  - Profiles: default `personal` (or `CHEZMOI_PROFILE`); `work` when the hostname matches the Zup or Itaú managed-machine patterns (`workplace` becomes `Zup` or `Itau`, and managed machines lose sudo, systemd and background services); `vps` when `CHEZMOI_VPS` is set, the hostname contains `vps`/`vnic` or starts with `instance-`, or the host is Ubuntu with user `ubuntu` over SSH without GUI.
  - Overrides: `CHEZMOI_PROFILE`, `CHEZMOI_VPS`, `CHEZMOI_FORCE_GUI`, `CHEZMOI_FORCE_HEADLESS`, `CHEZMOI_SKIP_SHELL_PROBES`. The last one only skips the WSL X11 probe; the Linux `/proc/1/cgroup` and `/.dockerenv` probes always run (CI sets it when rendering the base config).
- `home/.chezmoidata/**` merges into the same data. Every file loads on every machine, including `home/.chezmoidata/vps/features.yaml`; restrict behavior with a guard template or `home/.chezmoiignore.tmpl`, never by the data file's directory.
- Feature flags (merged `.features` namespace):

| Keys | Source | Value |
|------|--------|-------|
| `ai.coding_assistants`, `ai.harness`, `ai.harness_tools`, `ai.spec_tools`, `ai.multiplexer` | `home/.chezmoidata/ai_tools.yaml` | all `true` |
| `dockge.install`, `tailscale.enabled`, `hermes.enabled`, `hermes.dashboard.enabled`, `hermes.agentmemory.enabled`, `hermes.camofox.enabled`, `hermes.composio.enabled` | `home/.chezmoidata/vps/features.yaml` | all `true`, on every machine |
| `ollama.version`, `ollama.path.logs`, `ollama.environments`, `ollama.localmodels.enabled`, `ollama.models` | `home/.chezmoidata/ollama.yaml` | `latest`, …, `false` |
| `ollama.install`, `ollama.mode` | `home/.chezmoi.yaml.tmpl` | `false`; `root` with sudo + systemd, else `user` |
| `idea.install.{linux,darwin,windows}`, `idea.version`, `idea.workplaces` | `home/.chezmoidata/idea.yaml` | `true`/`true`/`false`, `2025.3.1.1`, `[]` |
| `repos.{personal,other,work}` | `home/.chezmoidata/repos.json` | all `true` |
| `sudo.enabled`, `systemd.enabled`, `runtime.background_services`, `kernels.install`, `rtl8821ce.install`, `i3.enabled`, `niri.enabled` | `home/.chezmoi.yaml.tmpl` | computed per host |

- `features.ai.hermes.*`, `features.ai.ollama.*` and `features.ai.omniroute.*` do not exist; use `features.hermes.*` and `features.ollama.*`. Only the orphan `home/.chezmoitemplates/common/caddyfile_hermes` still references `features.ai.hermes`.
- Other top-level data keys: `ai_tools`, `packages`, `fonts`, `linux` (kernels), `omniroute` (unused), `repos`, `termux`.
- Secrets: never inline a value. The user adds it with `chezmoi add --encrypt`, and templates read it with `{{ include (joinPath .chezmoi.sourceDir "dot_keys" "encrypted_<name>.txt.asc") | decrypt | trim }}` (pattern in `home/dot_hindsight/coding-agent.json.tmpl`). Agents never read, decrypt, edit or recreate `encrypted_*.asc` (`AGENTS.md`).

**Build:**
- `.chezmoiroot` - `home`.
- `home/.chezmoiignore.tmpl` - OS filters (`.chezmoiscripts/<os>/**`, `.chezmoidata/<os>/**`), Termux filter, VPS filter (drops WM, fonts, drivers, virtualisation, Nix, paru, Instivo VPN, Neovim/tmux builds, i3/niri configs), non-VPS filter (drops `.chezmoiscripts/vps/**`, `.local/bin/hermes-sync`, `.local/bin/omniroute-sync`), and two near-total exclusion blocks for the Omarchy host and for Itaú machines.
- `home/.chezmoiexternals/*.toml.tmpl` - Catppuccin atuin themes and delta gitconfig, polybar/rofi themes, tpm, wallpapers (`refreshPeriod = "168h"`); `firefox.toml.tmpl` and `icons.toml.tmpl` are empty.
- `home/.chezmoitemplates/` - guards (`common/script_is_not_ephemeral`, `common/script_is_not_headless`, `linux/script_linux_only`, `linux/script_arch_based_only` (EndeavourOS/CachyOS only; pure Arch excluded on purpose), `linux/script_ubuntu_only`, `darwin/script_darwin_only`, `windows/script_windows_only`, `workplace/script_is_{vps,not_vps,zup,not_zup,instivo}`) and helpers (`common/script_helper`, `common/script_eval_mise`, `common/script_release_helpers`, `common/script_validate_completions_path`). `workplace/script_is_instivo` never passes by design (legacy, phase 1 D-01).
- Script order: numeric prefixes per `run_{once,onchange}_{before,after}_` within `home/.chezmoiscripts/{linux,unix,darwin,termux,vps,windows}/` (50 scripts). Start each bash script with the guard templates, then the feature-flag check.
- `.forgejo/workflows/validate.yml` + `ci/` - see Testing.
- `.gitignore` ignores `.claude/`. `.gitattibutes` is misspelled, so git never reads it and its `eol` rules (including `*.sh text eol=crlf`) have no effect; `git check-attr -a` reports nothing.

## Platform Requirements

**Development:**
- `git`, `chezmoi`, `gpg` with the private key for the configured recipient (without it, apply fails on every `encrypted_*.asc`), and a Nerd Font.
- Linux: EndeavourOS/CachyOS (Arch path) or Ubuntu (incl. WSL). Pure Arch (`osid: linux-arch`) is excluded by `linux/script_arch_based_only` because it lacks `[multilib]` and an AUR helper.
- macOS (Intel or Apple Silicon) with MacPorts and Homebrew.
- Windows (native) with winget and Scoop; all zsh files and `home/.chezmoiscripts/unix/**` are ignored there. WSL follows the Linux path.
- Termux on Android (`osid: android`, `features.systemd.enabled` false).
- Ephemeral environments (CI, Codespaces, Gitpod, Replit, devcontainers) skip most scripts via `common/script_is_not_ephemeral`; container heuristics only feed `headless`.
- Managed work machines: Zup (WSL Ubuntu laptop, fixture `ci/profiles/linux-user.yaml`) and Itaú (Windows; `home/.chezmoiignore.tmpl` keeps only `~/.config/git/`, `~/.devin/`, `~/.hermes/`, `~/.hindsight/`, `~/.keys/`, `~/.ssh/`, `~/.camofox/`, `~/.wakatime.cfg`, runs no scripts, and uses `gpg` from `PATH`).
- Local CI: `bash ci/bootstrap-tools.sh && bash ci/render.sh gate` on Linux or Git Bash.

**Production:**
- VPS on Oracle Cloud (Always Free), modeled by `ci/profiles/vps.yaml`: Ubuntu 24.04 (`noble`) `arm64`, `*-oracle` kernel, user `ubuntu`, hostname `instance-*`, SSH, headless, sudo + systemd.
- Prerequisites outside the repo: Docker Engine + Compose v2, the external network `edge-network` (`docker network create edge-network`), `tailscale up`, and the Oracle VCN security list rules (managed in the console).
- Node via mise for the host-level npm installs (AgentMemory, CamoFox).
- Outbound HTTPS for Caddy ACME, image pulls, installers and LLM providers; inbound 80/443 opened in both `ufw` and the Oracle security list. Docker-published ports bypass `ufw`.

---

*Stack analysis: 2026-12-04*
