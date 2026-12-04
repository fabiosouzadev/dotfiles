---
last_mapped_commit: 03c540a4562c5dfb137d0506d41f080e78b910d4
last_mapped_at: 2026-12-04
---
# Codebase Structure

**Analysis Date:** 2026-12-04

## Directory Layout

```text
chezmoi/                                  # repo root (remote: Codeberg, public)
├── .chezmoiroot                          # contains `home`: chezmoi's source state is home/
├── .forgejo/workflows/validate.yml       # CI: jobs `templates` and `compose` on `codeberg-small`
├── .gitattibutes                         # misspelled name, so git ignores it (see Special Directories)
├── .gitignore                            # ignores `.claude/` (local GSD install, absent from checkout)
├── .gsd/                                 # local GSD runtime state, self-ignored (`.gsd/.gitignore` is `*`)
├── .planning/                            # GSD planning, committed
│   ├── PROJECT.md  REQUIREMENTS.md  ROADMAP.md  STATE.md  config.json  state.json
│   ├── codebase/                         # these maps (7 documents, English)
│   └── phases/
│       ├── 01-apply-em-todo-perfil-e-ci/          # Phase 1 (complete): CONTEXT, DISCUSSION-LOG, RESEARCH, PATTERNS, 6 PLAN/SUMMARY pairs, REVIEW(+DISPOSITION), SECURITY, VERIFICATION
│       └── 02-rede-da-vps-com-caddy-e-tailscale/  # Phase 2: 02-CONTEXT.md, 02-DISCUSSION-LOG.md
├── AGENTS.md                             # agent rules (pt-BR): Hindsight bank, conventions, encrypted-file rule
├── README.md                             # user overview (pt-BR)
├── ci/                                   # CI scripts; never applied to a machine
│   ├── bootstrap-tools.sh                # pinned chezmoi 2.74.2, shellcheck 0.11.0, jq 1.8.2, docker-compose 5.8.0 (SHA-256)
│   ├── render.sh                         # subcommands: base-config | one | gate | drift
│   ├── check-regressions.sh              # 13 named assertions on rendered output
│   ├── test-release-helpers.sh           # 9 hermetic cases for common/script_release_helpers
│   ├── self-test.sh                      # 7 mutations proving each gate fails
│   ├── compose-config.sh                 # `docker compose config -q` on 14 compose files
│   └── profiles/                         # fixtures: linux-arch, linux-user, macos, termux, vps (.yaml)
├── docs/                                 # user docs (pt-BR): README, arquitetura, estrutura,
│                                         #   stack-e-integracoes, convencoes-e-testes, pontos-de-atencao
└── home/                                 # chezmoi source state (256 tracked files, 44 encrypted)
    ├── .chezmoi.yaml.tmpl                # config template: detection → data; GPG encryption
    ├── .chezmoiignore.tmpl               # target filter per osid / termux / vps / workplace / hostname
    ├── .chezmoidata/                     # 17 data files, all loaded on every machine
    │   ├── ai_tools.yaml  idea.yaml  ollama.yaml  omniroute.yaml  repos.json
    │   ├── darwin/      fonts.yaml  packages.toml
    │   ├── linux/       fonts.yaml  kernels.yaml  linux.wm.json
    │   │   └── packages/  archlinux.yaml  ubuntu.json  ubuntu-gui.json
    │   ├── termux/      data.yaml
    │   ├── vps/         features.yaml
    │   └── windows/     fonts.yaml  packages.yaml
    ├── .chezmoiexternals/                # 7 *.toml.tmpl: atuin, git, i3, tmux, wallpapers (active); firefox, icons (commented out)
    ├── .chezmoiscripts/                  # 50 run scripts
    │   ├── linux/    (24)                # kernels, zram, drivers, paru, arch/ubuntu packages, zsh, keyboard, fzf, nix,
    │   │                                 #   devops, virtualisation, WM, bluetooth, nvim/tmux builds, ollama, delta,
    │   │                                 #   IDEA, fonts, openvpn3 + Instivo VPN (legacy, never run)
    │   ├── unix/     (10)                # Linux+macOS: mise, speckit, cursor, glab, lazygit, wakatime, atuin,
    │   │                                 #   tailscale, AI tools, clone repos
    │   ├── darwin/   (5)                 # macports, homebrew, tmux build, ollama, IDEA
    │   ├── vps/      (4)                 # dockge (starts it), caddy (host apt), agentmemory (npm), camofox (npm)
    │   ├── windows/  (4)                 # PowerShell: winget, scoop, glab, IDEA
    │   └── termux/   (3)                 # base packages, SSH to VPS, tailscale
    ├── .chezmoitemplates/                # 17 partials, no file extension
    │   ├── common/     script_helper  script_is_not_ephemeral  script_is_not_headless  script_eval_mise
    │   │               script_validate_completions_path  script_release_helpers  caddyfile_hermes (unused)
    │   ├── darwin/     script_darwin_only
    │   ├── linux/      script_linux_only  script_ubuntu_only  script_arch_based_only
    │   ├── windows/    script_windows_only
    │   └── workplace/  script_is_vps  script_is_not_vps  script_is_zup  script_is_not_zup  script_is_instivo (legacy)
    ├── dot_zshrc.tmpl                    # ~/.zshrc: ZDOTDIR=$HOME, sources ~/.zshrc.d/*.zsh
    ├── dot_zprofile.tmpl                 # MacPorts PATH on macOS only
    ├── dot_bashrc                        # standalone bashrc (does not read ~/.zshrc.d)
    ├── dot_zshrc.d/                      # 18 NNN-*.zsh.tmpl + termux.zsh.tmpl + 4 encrypted_NNN-*.zsh.asc
    ├── private_dot_config/               # ~/.config: 23 directories + greenclip.toml, starship.toml
    │   ├── git/                          # config.tmpl + 6 config.<context>.inc.tmpl
    │   ├── homebrew/                     # Brewfile/Caskfile/Masfile.tmpl rendered from darwin/packages.toml
    │   ├── private_systemd/private_user/ # hermes-dashboard.service.tmpl, omniroute.service.tmpl
    │   └── aichat/ autostart/ bat/ dunst/ glab-cli/ herdr/ hypr/ i3/ kitty/ mise/ networkmanager_dmenu/
    │       niri/ opencode/ picom/ private_Antigravity/ private_atuin/ rbw/ tmux/ wezterm/ xorg.conf.d/
    ├── private_dot_ssh/                  # 6 encrypted keys, 4 public keys, private_known_hosts.tmpl
    ├── private_dot_mozilla/              # Firefox installs.ini, profiles.ini, user.js ×2 (Linux only)
    ├── private_dot_coderabbit/           # encrypted auth.json
    ├── private_dot_zup-worker/           # encrypted token
    ├── private_dot_wakatime.cfg.tmpl     # ~/.wakatime.cfg (key via include | decrypt)
    ├── dot_aws/                          # private_config.tmpl + encrypted credentials
    ├── dot_camofox/cookies/              # encrypted cookie file, mounted read-only into hermes and camofox
    ├── dot_claude/settings.json.tmpl     # Claude Code → OmniRoute
    ├── dot_claude-code-router/config.json
    ├── dot_codex/                        # auth.json.tmpl, private_config.toml.tmpl, omniroute.config.toml.tmpl
    ├── dot_devin/mcp_config.json.tmpl    # Devin MCP servers (Windows paths)
    ├── dot_hermes/                       # ~/.hermes = Hermes container /opt/data
    │   ├── config.yaml.tmpl              # 2552 lines, no template actions
    │   ├── encrypted_private_dot_env.asc  encrypted_private_google_token.json.asc
    │   │   encrypted_private_matrix-recovery-key.txt.asc
    │   ├── hindsight/private_config.json.tmpl     # Hermes → http://hindsight:8888, bank hermes-bank
    │   ├── home/                         # documents/ (encrypted PDF), dot_config/himalaya/config.toml.tmpl
    │   └── skills/devops/linkedin-camofox-cookie-import/SKILL.md.tmpl
    ├── dot_hindsight/coding-agent.json.tmpl       # Hindsight coding-agents plugin config
    ├── dot_keys/                         # 5 encrypted single-line keys (deployed to ~/.keys and read via include | decrypt)
    ├── dot_local/
    │   ├── bin/                          # executable_hermes-sync, executable_omniroute-sync (VPS only)
    │   └── opt/
    │       ├── dockge/compose.yaml.tmpl  # started by vps/run_once_after_505-install-dockge
    │       └── stacks/                   # 13 Docker Compose stacks
    │           ├── caddy/          Caddyfile.tmpl, compose.yaml.tmpl
    │           ├── camofox/        compose.yaml.tmpl, encrypted_dot_env.asc
    │           ├── hermes/         compose.yaml.tmpl
    │           ├── hindsight/      compose.yaml.tmpl, encrypted_dot_env.asc
    │           ├── ollama/         compose.yaml.tmpl, encrypted_dot_env.asc
    │           ├── omniroute/      compose.yaml.tmpl, encrypted_dot_env.asc, Dockerfile (unused),
    │           │                   restore/ (encrypted config.sql, sync/ manifest + backup note)
    │           ├── openknowledge/  compose.yaml.tmpl, Dockerfile, entrypoint.sh, secrets/ (3 encrypted)
    │           ├── openwebui/      compose.yaml.tmpl
    │           ├── postgres/       compose.yaml.tmpl, encrypted_dot_env.asc, init-databases.sh
    │           ├── qdrant/         compose.yaml.tmpl, encrypted_dot_env.asc
    │           ├── redis/          compose.yaml.tmpl
    │           ├── synapse/        compose.yaml.tmpl, encrypted_dot_env.asc, 4 encrypted secret files,
    │           │                   data/ (homeserver.yaml.tmpl, 3 *.log.config.tmpl, 3 encrypted signing keys)
    │           └── uptime-kuma/    compose.yaml.tmpl
    ├── dot_m2/settings.xml.tmpl          # Maven
    ├── dot_qwen/settings.json.tmpl       # Qwen Code
    └── dot_screenlayout/                 # executable_i3_detect_displays.sh, executable_monitor.sh.tmpl
```

## Directory Purposes

**Repo root:**
- Purpose: holds the source state plus repo tooling. Only `home/` is applied (`.chezmoiroot`).
- Contains: `ci/`, `docs/`, `.forgejo/`, `.planning/`, `README.md`, `AGENTS.md`, `.gitignore`, `.gitattibutes`.
- Key files: `.chezmoiroot`, `AGENTS.md` (rules for agents in this repo), `.forgejo/workflows/validate.yml`.

**`home/`:**
- Purpose: chezmoi source state; every non-special entry becomes a target under `~`.
- Contains: special chezmoi files and directories (`.chezmoi*`), dotfiles (`dot_*`, `private_dot_*`), encrypted secrets (`encrypted_*.asc`).
- Key files: `home/.chezmoi.yaml.tmpl`, `home/.chezmoiignore.tmpl`.

**`home/.chezmoidata/`:**
- Purpose: static data and flags merged into template data.
- Contains: YAML, JSON and TOML; one file per topic at the root, platform subdirectories for package and font lists. Every file loads on every machine.
- Key files: `home/.chezmoidata/ai_tools.yaml` (AI tool registry and `features.ai.*`), `home/.chezmoidata/vps/features.yaml` (`features.dockge`, `features.tailscale`, `features.hermes.*`), `home/.chezmoidata/linux/packages/archlinux.yaml`, `home/.chezmoidata/linux/packages/ubuntu.json`, `home/.chezmoidata/darwin/packages.toml`, `home/.chezmoidata/windows/packages.yaml`.

**`home/.chezmoiscripts/`:**
- Purpose: run scripts executed during `chezmoi apply`; the directory groups them by platform.
- Contains: bash `.sh.tmpl` (`linux/`, `unix/`, `darwin/`, `vps/`, `termux/`) and PowerShell `.ps1.tmpl` (`windows/`). Three Linux scripts have no `.sh` (`run_once_before_104-install-cirrus-driver-for-macbook.tmpl`, `run_once_before_223-compile-nvim.tmpl`, `run_once_before_224-compile-tmux.tmpl`) and run through their shebang.
- Key files: `home/.chezmoiscripts/unix/run_once_after_590-install-ai-tools.sh.tmpl`, `home/.chezmoiscripts/linux/run_onchange_before_201-install-arch-packages.sh.tmpl`, `home/.chezmoiscripts/linux/run_onchange_before_202-install-ubuntu-packages.sh.tmpl`, `home/.chezmoiscripts/vps/run_once_after_505-install-dockge.sh.tmpl`.

**`home/.chezmoitemplates/`:**
- Purpose: partials included with `{{ template "<scope>/<name>" . }}`; never deployed.
- Contains: guards (render `exit 0`), `common/script_helper` (strict mode and logging), `common/script_release_helpers`, `common/script_eval_mise`, `common/script_validate_completions_path`.
- Key files: `home/.chezmoitemplates/common/script_helper`, `home/.chezmoitemplates/common/script_release_helpers`, `home/.chezmoitemplates/linux/script_arch_based_only` (the rule is documented in the file), `home/.chezmoitemplates/workplace/script_is_instivo` (legacy, always exits).

**`home/.chezmoiexternals/`:**
- Purpose: download upstream files, archives and git repos into target paths.
- Contains: `*.toml.tmpl` keyed by target path (`[".config/tmux/plugins/tpm"]`).
- Key files: `home/.chezmoiexternals/tmux.toml.tmpl`, `home/.chezmoiexternals/i3.toml.tmpl`, `home/.chezmoiexternals/wallpapers.toml.tmpl`.

**`home/dot_zshrc.d/`:**
- Purpose: modular zsh configuration loaded alphabetically by `~/.zshrc`.
- Contains: 18 numbered templates, `termux.zsh.tmpl`, 4 encrypted modules (`encrypted_300-ai-api-keys`, `encrypted_403-instivo`, `encrypted_404-zup-keys`, `encrypted_405-github-keys`).
- Key files: `099-zshenv.zsh.tmpl` (`EDITOR`, `PATH` from `.dirs.bin`), `101-zinit-plugins.zsh.tmpl`, `605-omniroute.zsh.tmpl` (`OMNIROUTE_API_KEY` via `include | decrypt`), `606-hermes.zsh.tmpl`, `999-autoload-compinit.zsh.tmpl`.

**`home/private_dot_config/`:**
- Purpose: `~/.config` with restricted permissions. `private_` restricts permissions; it does not encrypt.
- Contains: 23 app directories plus `greenclip.toml`, `starship.toml`; mostly plain files and templates.
- Key files: `home/private_dot_config/git/config.tmpl` (picks `config.zup.inc`, `config.itau.inc`, `config.vps.inc` or `config.personal.inc` by `.settings.workplace`/`.settings.vps`; `config.agents.inc.tmpl` is not included), `home/private_dot_config/mise/config.toml.tmpl`, `home/private_dot_config/opencode/opencode.json.tmpl`, `home/private_dot_config/private_systemd/private_user/omniroute.service.tmpl`.

**`home/dot_local/opt/stacks/`:**
- Purpose: VPS services; deployed to `~/.local/opt/stacks/`, the directory Dockge manages.
- Contains: one directory per stack named after the service (and its `container_name`), each with `compose.yaml.tmpl` and optionally `encrypted_dot_env.asc`, a Dockerfile, init scripts or data.
- Key files: `home/dot_local/opt/stacks/caddy/Caddyfile.tmpl`, `home/dot_local/opt/stacks/caddy/compose.yaml.tmpl`, `home/dot_local/opt/stacks/hindsight/compose.yaml.tmpl`, `home/dot_local/opt/stacks/omniroute/compose.yaml.tmpl`, `home/dot_local/opt/stacks/postgres/init-databases.sh`.

**`home/dot_hermes/`:**
- Purpose: Hermes agent data directory (`~/.hermes`), bind-mounted as `/opt/data` by `home/dot_local/opt/stacks/hermes/compose.yaml.tmpl` and read by the `hermes-dashboard` user unit.
- Contains: `config.yaml.tmpl`, encrypted `.env`, Google token and Matrix recovery key, the Hindsight client config, a skill, and the agent's `home/`.
- Key files: `home/dot_hermes/config.yaml.tmpl`, `home/dot_hermes/hindsight/private_config.json.tmpl`.

**`home/dot_keys/`:**
- Purpose: single-line secrets referenced by other templates.
- Contains: `encrypted_<name>-key.txt.asc` (Hindsight, OmniRoute, OmniRoute-Zup, WakaTime, bulk-metadata-edit).
- Key files: consumed via `joinPath .chezmoi.sourceDir "dot_keys" "<file>"` in `home/dot_zshrc.d/605-omniroute.zsh.tmpl`, `home/dot_claude/settings.json.tmpl`, `home/dot_hindsight/coding-agent.json.tmpl`, `home/private_dot_wakatime.cfg.tmpl`, `home/dot_devin/mcp_config.json.tmpl`.

**`ci/`:**
- Purpose: render-only validation of `home/` for five simulated profiles.
- Contains: bash scripts plus YAML fixtures. Exit codes: 0 ok, 1 failures, 2 usage or D-09 violation.
- Key files: `ci/render.sh`, `ci/profiles/vps.yaml`, `ci/check-regressions.sh`, `ci/compose-config.sh`.

**`docs/`:**
- Purpose: user-facing technical documentation in pt-BR.
- Contains: `docs/README.md` (index), `docs/arquitetura.md`, `docs/estrutura.md`, `docs/stack-e-integracoes.md`, `docs/convencoes-e-testes.md`, `docs/pontos-de-atencao.md` (issue catalog A1–A6, M1–M10, B1–B10 that the roadmap requirements come from).
- Key files: `docs/convencoes-e-testes.md` (script skeleton, guard table, CI usage, Plan B runner).

**`.planning/`:**
- Purpose: GSD planning state and artifacts.
- Contains: `PROJECT.md`, `REQUIREMENTS.md`, `ROADMAP.md` (4 phases), `STATE.md` (current phase), `config.json`, `state.json`, `codebase/`, `phases/NN-<slug>/`.
- Key files: `.planning/STATE.md`, `.planning/ROADMAP.md`, `.planning/phases/02-rede-da-vps-com-caddy-e-tailscale/02-CONTEXT.md`.

## Key File Locations

**Entry Points:**
- `home/.chezmoi.yaml.tmpl`: config template rendered by `chezmoi init`; every `.settings`/`.dirs`/`.features`/`.gpg` value comes from here or from `home/.chezmoidata/`.
- `home/.chezmoiignore.tmpl`: decides which targets exist on a machine.
- `home/dot_zshrc.tmpl`: interactive zsh entry; loads `~/.zshrc.d/*.zsh`.
- `home/dot_local/opt/dockge/compose.yaml.tmpl`: VPS stack manager (port 5001), started by `home/.chezmoiscripts/vps/run_once_after_505-install-dockge.sh.tmpl`.
- `home/dot_local/opt/stacks/caddy/Caddyfile.tmpl`: HTTP ingress for every public VPS service.
- `.forgejo/workflows/validate.yml`: CI entry on push to `main` and manual dispatch.

**Configuration:**
- `home/.chezmoidata/vps/features.yaml`: VPS feature flags (global data).
- `home/.chezmoidata/ai_tools.yaml`: AI tools and `features.ai.*`.
- `home/.chezmoidata/ollama.yaml`: Ollama version, environment variables, models, `localmodels.enabled`.
- `home/.chezmoidata/idea.yaml`: IntelliJ IDEA per-OS install switch, pinned version, workplace filter.
- `home/.chezmoidata/repos.json`: repositories cloned by `home/.chezmoiscripts/unix/run_onchange_after_605-clone-my-repos.sh.tmpl`.
- `home/.chezmoiexternals/*.toml.tmpl`: upstream assets.
- `home/private_dot_config/git/config.tmpl`: git config with context includes and `gpg.program` from `.gpg.program`.

**Core Logic:**
- `home/.chezmoiscripts/unix/run_once_after_590-install-ai-tools.sh.tmpl`: data-driven AI tool installer (npm, curl, git clone into `~/.local/src`).
- `home/.chezmoiscripts/unix/run_once_after_503-install-mise.sh.tmpl`: mise runtime manager.
- `home/.chezmoiscripts/linux/run_once_after_504-install-ollama.sh.tmpl` / `home/.chezmoiscripts/darwin/run_once_after_504-install-ollama-darwin.sh.tmpl`: native Ollama (`features.ollama.install` is `false` in `home/.chezmoi.yaml.tmpl`).
- `home/.chezmoiscripts/unix/run_once_after_556-configure-tailscale.sh.tmpl`: installs Tailscale on Linux and checks its status on macOS; skipped on Zup and in ephemeral environments.
- `home/.chezmoitemplates/common/script_release_helpers`: version discovery used by the lazygit, atuin, glab and Ollama installers.
- `home/dot_local/opt/stacks/hindsight/compose.yaml.tmpl`: Hindsight (PostgreSQL with pgvector, LLM via OmniRoute).
- `home/dot_local/bin/executable_hermes-sync`, `home/dot_local/bin/executable_omniroute-sync`: state sync back into the source state.

**Testing:**
- `ci/render.sh`: render gate, shellcheck, fixture drift; `one` mode renders a single file for a profile.
- `ci/check-regressions.sh`: regression assertions (A4, A5, M2, M4, B7, HW-103, HW-104, REL-04).
- `ci/self-test.sh`: mutation self-test of the gates.
- `ci/test-release-helpers.sh`: tests for `common/script_release_helpers`.
- `ci/compose-config.sh`: compose validation for all files under `home/dot_local/opt`.
- `ci/profiles/*.yaml`: simulated machines; must contain every `settings`/`dirs`/`features`/`gpg` key computed by `home/.chezmoi.yaml.tmpl`.

## Naming Conventions

**Files (chezmoi source attributes):**
- `dot_<name>` → `.<name>`: `home/dot_zshrc.tmpl` → `~/.zshrc`.
- `private_` → no group/other permissions; does not encrypt: `home/private_dot_config/` → `~/.config` (0700).
- `encrypted_` + `.asc` → GPG-armored, decrypted on apply, prefix and suffix dropped: `home/dot_local/opt/stacks/hindsight/encrypted_dot_env.asc` → `~/.local/opt/stacks/hindsight/.env`.
- `executable_` → executable bit: `home/dot_local/bin/executable_hermes-sync` → `~/.local/bin/hermes-sync`.
- `readonly_` → read-only: `home/private_dot_ssh/encrypted_private_readonly_ssh-key-oracle-dev-2.key.asc` → `~/.ssh/ssh-key-oracle-dev-2.key`.
- `empty_` → keep the file even when empty: `home/private_dot_config/dunst/empty_dunstrc` → `~/.config/dunst/dunstrc`.
- `literal_` → stop parsing attributes: `home/private_dot_config/i3/scripts/executable_literal_empty_workspace` → `~/.config/i3/scripts/empty_workspace`.
- `.tmpl` → rendered as a Go template.
- Attribute order for files: `encrypted_` → `private_` → `readonly_` → `empty_` → `executable_` → `dot_` (example: `encrypted_private_dot_env.asc`).
- Always refer to deployed files by target name. `private_readonly_ssh-key-oracle-dev-2.key` in `home/.chezmoidata/termux/data.yaml` and `home/.chezmoiscripts/termux/run_once_after_100-termux-ssh-setup.sh.tmpl` is a source-style name that doesn't exist in `~/.ssh`.

**Scripts:**
- Pattern: `run_<once|onchange>_<before|after>_<NNN>-<verb>-<target>.<sh|ps1>.tmpl`, for example `home/.chezmoiscripts/unix/run_once_after_536-install-atuin.sh.tmpl`. Verbs: `install`, `configure`, `compile`, `init`, `clone`.
- Target name (used for ordering and for `.chezmoiignore.tmpl`): the directory plus `NNN-<verb>-<target>.<ext>`, for example `.chezmoiscripts/linux/216-install-wm.sh`.
- Number ranges (`README.md`, "Faixas de numeração dos scripts"): `099–199` system base (kernels, zram, drivers, paru, Termux packages), `200–299` system packages and core tools, `500–599` runtimes and tools, `600–699` post-configuration (repo clone, VPN). Termux's after-scripts use `100`/`101`. Numbers order scripts only inside one directory.

**zsh modules:**
- Pattern: `home/dot_zshrc.d/NNN-<name>.zsh.tmpl`; secrets as `encrypted_NNN-<name>.zsh.asc`.
- Ranges: `0xx`/`1xx` shell base (env, zinit, history, fzf, keybindings, vi mode), `2xx` aliases and atuin, `3xx` integrations and API keys, `4xx` per-context keys, `5xx` work, `6xx` AI tools, `999` compinit last. Non-numbered `termux.zsh.tmpl` sorts after the digits.

**Data, partials, stacks, CI, docs:**
- Data: topic files at `home/.chezmoidata/<topic>.{yaml,json}`; platform lists under `home/.chezmoidata/<platform>/`. Match the neighbor file's format. Nest keys the way the existing files do (`packages.linux.arch.core`, `packages.linux.ubuntu.apt`, `packages.windows.scoop`, `packages.homebrew.brew`, `fonts.linux.nerdfonts`, `features.<feature>.*`), because all files merge into one namespace.
- Partials: `home/.chezmoitemplates/<scope>/script_<condition>`, no extension (`script_is_not_vps`, `script_ubuntu_only`).
- Stacks: `home/dot_local/opt/stacks/<service>/compose.yaml.tmpl`. The service name, `container_name` and Caddy upstream host match (`hindsight` ↔ `reverse_proxy hindsight:8888`). Secrets in `encrypted_dot_env.asc`.
- Systemd user units: `home/private_dot_config/private_systemd/private_user/<name>.service.tmpl`.
- CI fixtures: `ci/profiles/<profile>.yaml`, named after the simulated machine.
- Planning: `.planning/phases/NN-<slug-pt-BR>/NN-CONTEXT.md`, `NN-MM-PLAN.md`, `NN-MM-SUMMARY.md`.
- Docs: `docs/<topic-pt-BR>.md`.

**Directories:**
- `home/.chezmoiscripts/<platform>/`: `linux`, `unix` (Linux and macOS), `darwin`, `vps`, `windows`, `termux`.
- `home/.chezmoitemplates/<scope>/`: `common`, `linux`, `darwin`, `windows`, `workplace`.
- `home/private_dot_config/<app>/`: one directory per application, `private_<app>` when the directory itself needs restricted permissions (`private_atuin`, `private_Antigravity`, `private_systemd/private_user`).

## Where to Add New Code

**New bootstrap script:**
- Primary code: `home/.chezmoiscripts/<platform>/run_<once|onchange>_<before|after>_<NNN>-<verb>-<target>.sh.tmpl` (`.ps1.tmpl` in `windows/`). Put Linux-and-macOS logic in `unix/`.
- Skeleton (`docs/convencoes-e-testes.md` §2): `#!/usr/bin/env bash`, `set -euo pipefail`, guards (`common/script_is_not_ephemeral`, an OS guard), `common/script_helper` before `workplace/script_is_vps`/`script_is_not_vps`, then `{{ if not .features.<flag> }}info "…"; exit 0{{ end }}`, then an idempotency check (`command -v`).
- Version discovery: include `common/script_release_helpers` right after `common/script_helper`, call `github_latest_tag owner/repo` or `gitlab_latest_tag <id>`, and check for an empty result.
- Re-run on data change: use `run_onchange_` and render the data into the body, or add `# Hash: {{ <data> | toJson | sha256sum }}`.
- Profile exclusion: an inline `{{ if .settings.vps }}exit 0{{ end }}` or a guard. If you add a line to `home/.chezmoiignore.tmpl`, use the target name (`.chezmoiscripts/linux/<NNN>-<name>.sh`) or a directory glob.
- Tests: rendering and shellcheck are automatic (`ci/render.sh gate`). For behavior that doesn't break rendering, add a `c_<id>` function and a `run` line to `ci/check-regressions.sh`, bump `TOTAL`, and optionally add a mutation to `ci/self-test.sh`.

**New system package or AI tool:**
- Packages: `home/.chezmoidata/linux/packages/archlinux.yaml`, `home/.chezmoidata/linux/packages/ubuntu.json` (GUI-only packages in `ubuntu-gui.json`: `gui`/`not_in_repos` are skipped on the VPS), `home/.chezmoidata/darwin/packages.toml`, `home/.chezmoidata/windows/packages.yaml`, `home/.chezmoidata/termux/data.yaml`.
- AI tools: an entry in `home/.chezmoidata/ai_tools.yaml` under `npm`, `curl` or `github`, with `feature_flag` set to one of `harness`, `harness_tools`, `spec_tools`, `multiplexer` or `composio.install`, and optional `env`, `completions_cmd`, `block_on_workplace`. A new `feature_flag` value also needs a branch in the `if eq .feature_flag` chain of `home/.chezmoiscripts/unix/run_once_after_590-install-ai-tools.sh.tmpl`.

**New zsh module:**
- Implementation: `home/dot_zshrc.d/NNN-<name>.zsh.tmpl` in the right range; wrap context-specific modules in `{{ if … }}` (pattern: `home/dot_zshrc.d/504-zup.zsh.tmpl`).
- Secrets: the user creates `encrypted_NNN-<name>.zsh.asc` with `chezmoi add --encrypt ~/.zshrc.d/NNN-<name>.zsh`. Agents never create encrypted files.

**New application config:**
- Implementation: `home/private_dot_config/<app>/` for `~/.config/<app>`, or `home/dot_<app>/` for `~/.<app>`. Use `.tmpl` when content varies by OS, profile or workplace.
- Secrets in a config: reference a key file with `{{ include (joinPath .chezmoi.sourceDir "dot_keys" "encrypted_<name>-key.txt.asc") | decrypt | trim }}`. The user adds the key file.
- Profile scoping: add target-path entries to the Itaú block (lines 138-186), the `omarchy` block (90-135) or the VPS block (41-80) of `home/.chezmoiignore.tmpl` as needed.
- Paths: `{{ .chezmoi.homeDir }}` or `.dirs.*`, never `/home/<user>` or `C:\Users\<user>`.

**New feature flag:**
- Environment-derived: add it to `$features` (or `$data.settings`) in `home/.chezmoi.yaml.tmpl`, add the key to all five `ci/profiles/*.yaml` (`bash ci/render.sh drift` enforces this), and run `chezmoi init` on each machine.
- Static choice: `features.<name>` in the matching file under `home/.chezmoidata/`. It is global, so pair it with a guard when it should apply to one profile only.

**New VPS stack:**
- Implementation: `home/dot_local/opt/stacks/<service>/compose.yaml.tmpl` with `container_name: <service>`, `expose:` for ports, the external `edge-network` if Caddy routes to it, and host paths from `{{ .chezmoi.homeDir }}`. `ci/compose-config.sh` picks it up automatically and validates it with an empty `.env`.
- Secrets: `env_file: .env` backed by `encrypted_dot_env.asc` (the user adds it), or `include | decrypt` of key files inside a template (pattern: `home/dot_local/opt/stacks/synapse/data/homeserver.yaml.tmpl`).
- Routing: a site block in `home/dot_local/opt/stacks/caddy/Caddyfile.tmpl` with `import common` and `reverse_proxy <service>:<port>`. Do not add `http://:<port>` listeners or host `ports:`; Phase 2 decisions D-01 and D-04 remove them.
- Startup: Dockge or `docker compose up -d`. No per-stack install script is needed.

**New CI check or profile:**
- Checks: `ci/check-regressions.sh` (render assertions), `ci/self-test.sh` (mutation proof), steps in `.forgejo/workflows/validate.yml`.
- Profiles: `ci/profiles/<name>.yaml` with the `chezmoi:` built-ins and every `settings`/`dirs`/`features`/`gpg` key; `ci/render.sh gate` picks up every `*.yaml` there.

**Utilities:**
- Shared shell helpers and guards: `home/.chezmoitemplates/common/` (cross-platform) or `home/.chezmoitemplates/<os|workplace>/`.
- User-run tools: `home/dot_local/bin/executable_<name>`. Add a line to the non-VPS block of `home/.chezmoiignore.tmpl` if the tool is VPS-only.

**Documentation:**
- User docs in pt-BR under `docs/`. Update `docs/estrutura.md` and `docs/arquitetura.md` when layout or flow changes. Planning artifacts go under `.planning/`; commits use Conventional Commits in English, directly on `main`.

## Special Directories

**`home/.chezmoitemplates/`:**
- Purpose: template partials; only reachable through `{{ template }}`.
- Generated: No
- Committed: Yes (never deployed; `ci/render.sh` doesn't render them on their own)

**`home/.chezmoidata/`:**
- Purpose: template data, loaded on every machine regardless of subdirectory.
- Generated: No
- Committed: Yes (never deployed; `.chezmoidata/...` lines in `home/.chezmoiignore.tmpl` have no effect)

**`home/.chezmoiscripts/`:**
- Purpose: scripts that run during apply; no directory is created in `~`.
- Generated: No
- Committed: Yes

**`home/.chezmoiexternals/`:**
- Purpose: external downloads written into targets (`~/.config/tmux/plugins/tpm`, `~/.config/polybar`, `~/.config/rofi`, `~/.config/atuin/themes`, `~/.config/git/themes/catppuccin.gitconfig`, `~/.config/wallpapers`).
- Generated: the downloaded content is generated at apply time and cached by chezmoi.
- Committed: only the `*.toml.tmpl` definitions.

**`home/dot_local/opt/stacks/omniroute/restore/`:**
- Purpose: encrypted OmniRoute config dump (`encrypted_private_config.sql.asc`) and sync manifest/backup note, written by `omniroute-sync push`.
- Generated: Yes, by `home/dot_local/bin/executable_omniroute-sync`.
- Committed: Yes (encrypted)

**`home/dot_local/opt/stacks/synapse/data/`:**
- Purpose: Synapse `/data` volume seed: `homeserver.yaml.tmpl`, log configs and encrypted signing keys. Only one server name is referenced by `homeserver.yaml.tmpl`; the other log config and signing key pairs are leftovers.
- Generated: No
- Committed: Yes

**VPS runtime data (outside the repo):**
- Purpose: `~/.local/opt/stacks/omniroute/data`, `~/.local/share/apps/dockge`, `~/.local/share/apps/uptime-kuma`, `~/.camofox/{profiles,traces}`, named Docker volumes, and runtime files under `~/.hermes` (SQLite state, sessions, logs).
- Generated: Yes, by the containers.
- Committed: No (the sync tools copy selected parts back, encrypted).

**`ci/`:**
- Purpose: CI tooling, outside the source state.
- Generated: No (temporary work dirs come from `mktemp -d`; tools go to `CI_TOOLS_DIR`, default `/tmp/dotfiles-ci-tools`).
- Committed: Yes

**`.planning/`:**
- Purpose: GSD project state, roadmap, phase artifacts, codebase maps.
- Generated: by GSD workflows.
- Committed: Yes

**`.gsd/`:**
- Purpose: local GSD runtime state (`dispatch-isolation-sentinel.json`).
- Generated: Yes
- Committed: No (`.gsd/.gitignore` contains `*`)

**`.claude/`:**
- Purpose: local GSD installation for Claude Code (reinstall command in `.gitignore`).
- Generated: Yes
- Committed: No (in `.gitignore`; absent from the current checkout). Not related to `home/dot_claude/`.

**`.gitattibutes` (file):**
- Purpose: intended line-ending rules, but the name is misspelled, so git does not read it.
- Generated: No
- Committed: Yes
- Note: do not just rename it. Its rules set `*.sh text eol=crlf`, which would check out bash scripts with CRLF and break them. Any working attributes file must keep `*.sh` as LF.

---

*Structure analysis: 2026-12-04*
