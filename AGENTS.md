<!-- GSD:project-start source:PROJECT.md -->

## Project

**Dotfiles Hardening, ciclo 2 (fabiosouzadev/dotfiles)**

Repositório chezmoi público (Codeberg, com mirror no GitHub) que descreve o ambiente completo do Fabio — shell, editores, CLIs, ferramentas de IA e segredos GPG — em Arch/Ubuntu/WSL, macOS, Termux, Windows (pessoal e a estação do Itaú) e numa VPS pessoal na Oracle Cloud com 13 stacks Docker Compose e o Dockge. Este segundo ciclo retoma o hardening do ciclo 1, cujo planejamento e CI foram apagados no commit `ab483ce`, e o amplia: limpa os segredos do histórico, fecha a VPS, cria backup com restore testado, corrige os bugs de apply do mapa de 2026-12-10, torna o bootstrap da VPS reproduzível, fixa versões e põe a documentação e o README em dia. CI, varredura de segredos e segredos por zona ficaram para a v2.

**Core Value:** Da internet só se alcança o Caddy em 80/443 com HTTPS; os painéis administrativos e o `docker.sock` só ficam ao alcance da tailnet — sem perder o acesso SSH/Tailscale à VPS.

### Constraints

- **Plataformas**: nenhuma mudança pode quebrar um perfil (Arch/Ubuntu pessoal, Zup/WSL, VPS, macOS, Termux, Windows pessoal, Itaú) — o repositório é o mesmo para todos
- **Acesso à VPS**: mudanças de rede e firewall não podem trancar o SSH/Tailscale; cada mudança precisa de caminho de volta documentado antes de ser aplicada
- **Segredos**: nenhum valor sensível em texto claro no repositório; o agente pode recriptografar com comandos que não exibem o conteúdo, com confirmação do usuário a cada vez, e nunca mostra valores de segredo
- **Reescrita de histórico**: o force-push no Codeberg só acontece com confirmação explícita do usuário na hora; clones existentes mantêm o histórico antigo, por isso a revogação vem antes
- **Custo**: soluções grátis ou dentro de cotas grátis (Oracle Always Free, Backblaze B2 10 GB)
- **Ação manual**: security list da Oracle, conta e bucket no B2, invalidar a sessão do LinkedIn, revogar e emitir chaves (OmniRoute, Hindsight) e gerar as chaves de criptografia novas são feitos pelo usuário, quando a fase correspondente chegar
- **Convenções**: documentação voltada ao usuário em pt-BR em `docs/`; Conventional Commits em inglês, direto em `main`; todo arquivo com fim de linha LF (`.gitattributes` `* text=auto eol=lf`; no Windows, `git ls-files --eol` deve mostrar `w/lf`)

<!-- GSD:project-end -->

<!-- GSD:stack-start source:codebase/STACK.md -->

## Technology Stack

## Languages

- Go `text/template` + sprig + chezmoi template functions (chezmoi version not pinned) - all 141 `*.tmpl` files under `home/` plus the 17 extension-less partials in `home/.chezmoitemplates/`. Machine detection, feature flags and secret injection are template logic; the central file is `home/.chezmoi.yaml.tmpl`.
- Bash - 46 bootstrap scripts in `home/.chezmoiscripts/{linux,unix,darwin,termux,vps}/` (all render with `#!/usr/bin/env bash`), plus `home/dot_local/bin/executable_hermes-sync` (337 lines), `home/dot_local/bin/executable_omniroute-sync` (1671 lines), `home/dot_screenlayout/executable_*.sh*` and `home/private_dot_config/i3/scripts/executable_literal_empty_workspace`. Scripts include `home/.chezmoitemplates/common/script_helper`, which sets `set -euo pipefail` and defines `info`/`warn`/`error`/`success`.
- Zsh - interactive shell. `home/dot_zshrc.tmpl:7-11` sources `~/.zshrc.d/*.zsh` in lexical order; 19 modules in `home/dot_zshrc.d/*.zsh.tmpl` plus 4 GPG-encrypted modules `home/dot_zshrc.d/encrypted_*.zsh.asc`.
- PowerShell - 4 Windows scripts in `home/.chezmoiscripts/windows/*.ps1.tmpl` (winget, Scoop, glab, IntelliJ IDEA); they use `$ErrorActionPreference = 'Stop'`.
- POSIX sh / SQL - `home/dot_local/opt/stacks/openknowledge/entrypoint.sh` (container entrypoint) and `home/dot_local/opt/stacks/postgres/init-databases.sh` (bash + SQL through `psql`).
- Python 3 (embedded heredocs, stdlib `json`/`sqlite3`) - inside `home/dot_local/bin/executable_hermes-sync` (lines 78-112 and 118+) and `home/dot_local/bin/executable_omniroute-sync` (`require_cmd python3` at lines 634 and 826). `python3` must exist on the VPS.
- Docker Compose YAML - 14 files: 13 stacks in `home/dot_local/opt/stacks/*/compose.yaml.tmpl` plus `home/dot_local/opt/dockge/compose.yaml.tmpl`. Dockerfiles: `home/dot_local/opt/stacks/openknowledge/Dockerfile`, `home/dot_local/opt/stacks/omniroute/Dockerfile`.
- Caddyfile - `home/dot_local/opt/stacks/caddy/Caddyfile.tmpl`; unused snippet `home/.chezmoitemplates/common/caddyfile_hermes`.
- Data and config formats - YAML/JSON/TOML in `home/.chezmoidata/` and `home/.chezmoiexternals/`; Lua (`home/private_dot_config/wezterm/wezterm.lua.tmpl`); KDL (9 niri files under `home/private_dot_config/niri/`); systemd units; INI; Firefox `user.js` (Betterfox v146, `home/private_dot_mozilla/private_firefox/*/user.js.tmpl`).

## Runtime

- chezmoi (Go binary) renders templates and runs scripts. No `home/.chezmoiversion` pins a minimum, but the layout needs a chezmoi 2.x that supports `.chezmoiroot`, `.chezmoidata/` directories, `.chezmoiexternals/` directories and `.chezmoiscripts/`.
- GnuPG is required to render anything that reads an `encrypted_*.asc` file. `home/.chezmoi.yaml.tmpl:290-296` sets `encryption: gpg`, one `recipient` and `args: [--quiet]`. chezmoi calls `gpg` from `PATH` because no `gpg.command` is set. The data value `.gpg.program` (`home/.chezmoi.yaml.tmpl:205-213`) is consumed only by `home/private_dot_config/git/config.tmpl:40-41`. It resolves to Scoop's `gpg.exe` on Windows, plain `gpg` on the Itau workstation, and `lookPath gpg|gpg2` elsewhere.
- mise is the polyglot runtime manager. `home/.chezmoiscripts/unix/run_once_after_503-install-mise.sh.tmpl` installs it with `curl https://mise.run | sh` (line 24), then runs `mise install -y` (line 49). Global tools live in `home/private_dot_config/mise/config.toml.tmpl`:
- Docker Engine + Compose v2 run every VPS stack. The repo does not install Docker on Ubuntu: Docker packages exist only in the Arch devops list (`home/.chezmoidata/linux/packages/archlinux.yaml:70-87`).
- Container runtimes:
- Arch-based Linux (EndeavourOS/CachyOS only): `pacman` + `paru`/`yay` for AUR.
- Ubuntu: `apt` + PPAs + signed vendor `.sources` + direct `.deb` URLs.
- macOS: MacPorts 2.9.3 built from source (`home/.chezmoiscripts/darwin/run_onchange_after_501-install-darwin-packages-macports.sh.tmpl:12-13`) plus Homebrew.
- Windows: `winget` + Scoop (buckets `main`, `extras`, `versions`, `nerd-fonts`).
- Termux: `pkg`, using the hard-coded list in `home/.chezmoiscripts/termux/run_once_before_099-termux-base-packages.sh.tmpl:13-23`. `termux.install.*` in `home/.chezmoidata/termux/data.yaml` is not read by any template.
- Nix (Determinate Systems installer) + `devenv`: `home/.chezmoiscripts/linux/run_once_before_207-install-nix.sh.tmpl:16-28`, skipped on Zup and on the VPS.
- Language-level installers:
- Lockfile: missing. No manager has a lockfile, and most versions float (`latest`, `nightly`, git HEAD). Explicit pins are listed under Key Dependencies.

## Frameworks

- chezmoi source-state engine:
- Docker Compose orchestrates the VPS services; Dockge (`louislam/dockge:1`) is a web UI over `~/.local/opt/stacks`.
- zinit is the zsh plugin manager (`home/dot_zshrc.d/100-install-zinit.zsh.tmpl`); TPM is the tmux plugin manager (`home/.chezmoiexternals/tmux.toml.tmpl`).
- Not detected in the tree. There is no test runner, no shellcheck config and no CI workflow.
- `README.md:218-221` and `docs/convencoes-e-testes.md:168-263` document `ci/*.sh` and `.forgejo/workflows/validate.yml`. Those paths do not exist in the working tree; they exist in git history at `ab483ce^`.
- Manual validation (`README.md:212-217`): `chezmoi execute-template < file.tmpl`, `chezmoi data`, `chezmoi apply --dry-run --verbose`, `chezmoi state delete-bucket --bucket=scriptState`. For stacks, run `docker compose -f <compose.yaml> config -q` on the rendered files.
- There is no build system.
- Editor: Neovim. It is built from source by `home/.chezmoiscripts/linux/run_once_before_223-compile-nvim.tmpl:88-94`; managed machines get the nightly release instead (line 18). Diff pager: `delta`.
- Image builds:

## Key Dependencies

- chezmoi + GnuPG + the private key of the configured recipient. Without the key, every template that calls `include ... | decrypt` fails. The repo has 44 `encrypted_*.asc` files, all ASCII-armored PGP messages; none use age.
- git, curl, jq - every installer path. `jq` has a pinned fallback (jq 1.8.2 with a per-arch SHA-256 check) in `home/.chezmoitemplates/common/script_release_helpers:25-131`.
- `home/.chezmoitemplates/common/script_release_helpers` provides:
- OmniRoute is the single LLM gateway for every AI client (see `INTEGRATIONS.md`).
- mise provides the Node/Python/Java/Go/uv runtimes used by the AI CLIs, by agent hooks (`/home/fabio.souza/.local/share/mise/shims/node` in `home/dot_claude/settings.json.tmpl` and `home/dot_qwen/settings.json.tmpl`) and by the native OmniRoute unit.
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
- Declared but unused data:
- AI CLIs (`home/.chezmoidata/ai_tools.yaml`, `feature_flag` in parentheses; installer `unix/run_once_after_590-install-ai-tools.sh.tmpl`, which exits on the VPS and in ephemeral environments):
- Shell and CLI toolchain:
- Desktop stack (non-VPS):

## Configuration

- Detection in `home/.chezmoi.yaml.tmpl`:
- Env overrides read at render time: `CHEZMOI_PROFILE`, `CHEZMOI_VPS`, `CHEZMOI_FORCE_GUI`, `CHEZMOI_FORCE_HEADLESS`, `CHEZMOI_SKIP_SHELL_PROBES`.
- Static data in `home/.chezmoidata/`, deep-merged with the config `data`:
- Rules to follow:
- No build configuration. Repo-level files:
- Re-run triggers:

## Platform Requirements

- Supported targets, from guards and ignore rules:
- Prerequisites (`README.md:46-53`):
- Bootstrap and update:
- Oracle Cloud VPS running Ubuntu as user `ubuntu` (profile `vps`). The evidence is the `instance-*` hostname rule, the Oracle VCN note in `home/.chezmoiscripts/vps/run_once_after_530-install-caddy.sh.tmpl:35` and the `ssh-key-oracle-dev-2` key.
- The Ubuntu release and CPU architecture are not declared anywhere in the repo. The Ollama user-mode installer downloads only `ollama-linux-amd64` (`home/.chezmoiscripts/linux/run_once_after_504-install-ollama.sh.tmpl:45`; not used on the VPS).
- Not automated by the repo (do these by hand):
- VPS scripts in `home/.chezmoiscripts/vps/`:

<!-- GSD:stack-end -->

<!-- GSD:conventions-start source:CONVENTIONS.md -->

## Conventions

- Go `text/template` + sprig in 141 `*.tmpl` files (81 contain template actions, 60 are static)
- Bash: 46 bootstrap scripts in `home/.chezmoiscripts/`, 2 standalone CLIs in `home/dot_local/bin/`
- Zsh modules in `home/dot_zshrc.d/`
- PowerShell: 4 scripts in `home/.chezmoiscripts/windows/`
- YAML / JSON / TOML data in `home/.chezmoidata/`
- Docker Compose stacks in `home/dot_local/opt/`

## Naming Patterns

| Prefix / suffix | Effect | Example |
|---|---|---|
| `dot_` | leading `.` | `home/dot_zshrc.tmpl` → `~/.zshrc` |
| `private_` | no group/other permissions | `home/private_dot_config/`, `home/private_dot_ssh/` (76 tracked paths) |
| `executable_` | +x | `home/dot_local/bin/executable_hermes-sync` (5 files) |
| `encrypted_` + `.asc` | GPG ASCII-armored, decrypted on apply | `home/dot_keys/encrypted_wakatime-key.txt.asc` (44 files) |
| `readonly_` | read-only target | `home/private_dot_ssh/private_readonly_ssh-key-oracle-dev-2.key.pub` |
| `empty_` | keep an empty file | `home/private_dot_config/dunst/empty_dunstrc`, `home/private_dot_config/networkmanager_dmenu/empty_config.ini` |
| `literal_` | stop attribute parsing | `home/private_dot_config/i3/scripts/executable_literal_empty_workspace` → `empty_workspace` |
| `.tmpl` | rendered as a template | all scripts, zsh modules, compose files, most configs |
- **Bootstrap scripts:** `home/.chezmoiscripts/<platform>/run_<once|onchange>_<before|after>_<NNN>-<verb>-<target>.<sh|ps1>.tmpl`
- **Shared partials:** `home/.chezmoitemplates/<scope>/script_<condition>`, no file extension. Scopes: `common/`, `linux/`, `darwin/`, `windows/`, `workplace/`. Guard names follow `script_<os>_only`, `script_is_<context>`, `script_is_not_<context>`.
- **Zsh modules:** `home/dot_zshrc.d/NNN-<topic>.zsh.tmpl`. Always use `.tmpl`, even for static modules (10 of them are static). Secret modules are named `encrypted_NNN-<topic>.zsh.asc`.
- **Data:**
- **Externals:** one TOML per upstream group, `home/.chezmoiexternals/<topic>.toml.tmpl` (`atuin`, `git`, `i3`, `tmux`, `wallpapers`). `firefox` and `icons` are fully commented out.
- **Per-context config includes:** `home/private_dot_config/git/config.<context>.inc.tmpl` (`personal`, `personal-ssh`, `vps`, `zup`, `itau`, `agents`), selected in `home/private_dot_config/git/config.tmpl:48-66`.
- **VPS stacks:**
- **Files that contain literal `{{ … }}` must not be `.tmpl`.** `home/dot_local/bin/executable_omniroute-sync:236-248` runs `docker inspect --format '{{.State.Running}}'` and is a plain file. The repo uses no `{{ "{{" }}` escapes and no `chezmoi:template:left-delimiter` directives.
- Bash functions are `snake_case` and start with a verb:
- The standalone CLIs (`home/dot_local/bin/executable_hermes-sync`, `home/dot_local/bin/executable_omniroute-sync`) share a function layout:
- PowerShell: approved `Verb-Noun` helpers declared at the top of every script: `Write-Info`, `Write-Ok`, `Write-Warn`, `Write-Err` (`home/.chezmoiscripts/windows/run_once_after_528-install-glab.ps1.tmpl:8-11`).
- Template partials are addressed by path: `{{ template "common/script_helper" . }}`. The only `define` (`caddyfile/hermes` in `home/.chezmoitemplates/common/caddyfile_hermes`) is not used anywhere.
- **Bash globals and constants:** `UPPER_SNAKE_CASE`. When a script handles a single tool, prefix with the tool name: `LG_TAG`, `LG_VERSION`, `LG_FILE` (`home/.chezmoiscripts/unix/run_once_after_529-install-lazygit.sh.tmpl:38-44`); likewise `GLAB_*`, `DELTA_*`, `TMUX_*`.
- **Bash function locals:** `local lower_snake`, declared at the top of the function and assigned from positional arguments: `local repo="$1"` (`home/.chezmoitemplates/common/script_release_helpers:137`).
- **Optional environment under `set -u`:** read it with a default, e.g. `"${GITHUB_TOKEN:-}"`, `"${TERMUX_VERSION:-}"`. Overridable settings get a default too: `OMNIROUTE_HOME="${OMNIROUTE_HOME:-${HOME}/.local/opt/stacks/omniroute}"` (`home/dot_local/bin/executable_omniroute-sync:75`).
- **Temporary directories:** name them `TMP_DIR` (`home/.chezmoiscripts/linux/run_once_after_533-install-idea-community.sh.tmpl:97`). Do not copy `unix/run_once_after_528-install-glab`, `…529-install-lazygit` and `…536-install-atuin`: they assign `TMPDIR=$(mktemp -d)`, which overwrites the standard variable for child processes.
- **PowerShell:** `PascalCase` for script-level values (`$Repo`, `$InstallBase`, `$BinDir`, `$TmpDir`), `camelCase` for locals (`$zipPath`, `$userPath`, `$pkgName`).
- **Go template variables:** `camelCase` (`$featureEnabled`, `$guiAvailable`, `$isVps`, `$wmName`, `$archPackages`). Exception: the secret-path snippet uses `$omniroute_key` / `$hindsight_key` (`home/dot_claude/settings.json.tmpl:1-4`); keep that name when you copy the snippet.
- **Data keys:**
- **`.settings.*`:** environment facts computed in `home/.chezmoi.yaml.tmpl:250-276`.
- **`.dirs.*`:** forward-slash paths `local`, `src`, `bin`, `workspaces.{prefix,personal,others,work,zup}` (`home/.chezmoi.yaml.tmpl:155-167`).
- **`.features.<name>`:** maps with an `enabled` or `install` boolean plus extra fields. chezmoi deep-merges two sources:
- **`.gpg.program`, `.pager`:** scalars.
- **Lists and records:**
- Put static flags in `.chezmoidata`. Only values derived from the environment belong in `home/.chezmoi.yaml.tmpl`, because every new key there needs `chezmoi init` on every machine before the next apply (rationale in `home/.chezmoitemplates/linux/script_arch_based_only:13-16`).

## Code Style

- **No tooling:** the repo has no formatter or editor config (no `.editorconfig`, `.shellcheckrc`, prettier or yamllint files).
- **Line endings:** LF everywhere. `.gitattributes` sets `* text=auto eol=lf`, and every tracked text file reports `i/lf w/lf`. chezmoi applies the working copy, not the index, so on Windows check each new file with `git ls-files --eol <file>` (expect `w/lf`).
- **Template whitespace:** use `{{-` / `-}}` on lines that contain only logic, and indent nested logic *inside* the delimiters so the rendered output stays flush left:
- **`if` spacing:** write `{{ if .x }}` with a space after `if`. Three files use `{{ if.settings.osid … }}`, which renders but is inconsistent: `home/.chezmoiscripts/linux/run_once_before_199-install-paru.sh.tmpl:7`, `.../linux/run_once_before_100-install-linux-kernels.sh.tmpl:11`, `home/dot_zshrc.d/200-aliases.zsh.tmpl:13`.
- **Shell indentation:** match the file you edit: 4 spaces in the release-download scripts (`home/.chezmoiscripts/unix/run_once_after_529-install-lazygit.sh.tmpl`), 2 spaces in `home/.chezmoitemplates/common/script_release_helpers`.
- **Quoting:** quote every expansion (`"$HOME/.local/bin"`, `"$(whoami)"`). Single-quote `trap` bodies: `trap 'rm -rf "$TMP_DIR"' EXIT`.
- **Distro tests:**
- **Modelines:** end each file with one:
- **Section banners:** follow the style of the file type:
- **No local enforcement:** there is no linter config, no pre-commit config and no active git hook (`.git/hooks` holds only samples; `core.hooksPath` is unset).
- **Shellcheck standard:** the repo's lint rule is `shellcheck --shell=bash --severity=warning --format=gcc`, run on the **rendered** script and defined in `ci/render.sh` (recoverable from `ab483ce^`, see `TESTING.md`). Template sources are never shellchecked directly.
- **No lint rule at all:** PowerShell, zsh modules and non-`.tmpl` files.

## Import Organization

#!/usr/bin/env bash
| Partial | Uses | Partial | Uses |
|---|---|---|---|
| `common/script_helper` | 43 | `workplace/script_is_vps` | 4 |
| `common/script_is_not_ephemeral` | 36 | `common/script_validate_completions_path` | 4 |
| `linux/script_linux_only` | 19 | `workplace/script_is_zup` | 2 |
| `workplace/script_is_not_zup` | 8 | `workplace/script_is_instivo` | 2 (always exits; legacy) |
| `darwin/script_darwin_only` | 5 | `linux/script_ubuntu_only` | 1 |
| `workplace/script_is_not_vps` | 5 | `common/script_eval_mise` | 1 |
| `common/script_release_helpers` | 5 | `windows/script_windows_only` | 0 |
| `linux/script_arch_based_only` | 4 | `common/script_is_not_headless` | 0 |
- `.chezmoi.homeDir`, `.chezmoi.sourceDir` (= `<repo>/home`), `.chezmoi.uid` / `.chezmoi.gid` (for compose `PUID`/`PGID`, `home/dot_local/opt/stacks/hermes/compose.yaml.tmpl:13-19`), `.dirs.local|bin|src`, `.dirs.workspaces.*`.
- Build paths with `joinPath`. For values also used on Windows, normalise separators with `| replace "\\" "/"` (`home/.chezmoi.yaml.tmpl:156-165`).
- Inside `range`, reach root data through `$` (`$.features.ai.harness`, `{{ template "common/script_validate_completions_path" $ }}`). Capture `.chezmoi` before the loop: `{{- $chezmoi := .chezmoi -}}` (`home/.chezmoiscripts/unix/run_once_after_590-install-ai-tools.sh.tmpl:10,64`).
- Refer to **target** paths, never source names. `home/.chezmoiscripts/termux/run_once_after_100-termux-ssh-setup.sh.tmpl:11` and `home/.chezmoidata/termux/data.yaml:30` point at `~/.ssh/private_readonly_ssh-key-oracle-dev-2.key`, but chezmoi writes that key to `~/.ssh/ssh-key-oracle-dev-2.key`.
- Do not copy these hardcoded absolute paths: `home/AppData/Roaming/devin/mcp_config.json.tmpl:9` (a Windows user-profile path) and `home/dot_local/opt/dockge/compose.yaml.tmpl:24` (`/home/ubuntu/.hermes`).

## Error Handling

- **Strict mode:** every bash script runs under `set -euo pipefail`, either explicitly or through `common/script_helper`. The 3 Termux scripts do not include the helper and set it explicitly. Under `set -u`, reference only variables the script defines itself: `home/.chezmoiscripts/unix/run_onchange_after_605-clone-my-repos.sh.tmpl:19,39` reads `$BREW_DIR`, which is never set in that script.
- **A script that does not apply exits 0.** Guards render `exit 0`. Feature flags log first, then exit:
- **Idempotency before side effects:**
- **Required steps fail loudly** with `error "…"` followed by `exit 1`: unsupported architecture, failed download, missing dependency. Example: `linux/run_once_after_504-install-ollama.sh.tmpl:35-38` exits when `zstd` is missing and says how to install it.
- **`|| true` is only for optional steps:** `systemctl --user enable --now agentmemory.service || true`, `sudo ufw allow 80/tcp || true`, `sudo swapoff -a || true`.
- **Helper failures propagate:** helpers print to stderr and return non-zero; callers chain `|| exit 1`, e.g. `LG_TAG=$(github_latest_tag jesseduffield/lazygit) || exit 1`.
- **Cleanup on exit:** `TMP_DIR=$(mktemp -d)` followed by `trap 'rm -rf "$TMP_DIR"' EXIT`.
- **Back up before editing system files:** `BACKUP_FILE="${GRUB_FILE}.bak_$(date +%Y%m%d%H%M%S)"` (`linux/run_once_before_102-configure-swapfile-zram.sh.tmpl:140-142`).
- **Verify pinned downloads:** `require_jq` downloads jq 1.8.2 and compares its SHA-256 before `chmod +x` (`script_release_helpers:89-119`).
- **Error messages include the fix:** `check_db_files` prints `Execute: omniroute-sync fix-permissions` (`executable_omniroute-sync:521-575`).
- **PowerShell:**
- **Template-time errors:** chezmoi renders with `missingkey=error`.

## Logging

- **Start and finish banners:** open each script with `info ">>>>>> 🦥 Installing lazygit 🦥 <<<<<<"` and close it with `success ">>> 🦥 Installed lazygit: … 🦥"`. Tool emojis are the norm (🐑 Ollama, 🦊 glab, 🐢 atuin, 🤖 AI tools, 🌐 Caddy, 🛜 Tailscale).
- **Skip messages:** `info ">> <Tool>: feature flag disabled, skipping <<"` or `info ">> VPS detected: skipping <thing>"`.
- **Language:** write new log messages in English, like most of `unix/` and `vps/`. Older scripts log in pt-BR (`linux/run_once_before_102-configure-swapfile-zram.sh.tmpl`, `linux/run_once_before_204-init-zsh.sh.tmpl`, the idea installers).
- **Stderr:** `error` writes to stdout. Library functions redirect explicitly (`error "…" >&2`, as in `script_release_helpers`).
- **PowerShell:** `Write-Info` / `Write-Ok` / `Write-Warn` / `Write-Err` with fixed-width tags (`"[INFO]    $msg"`) and colors.
- **Termux scripts** (`home/.chezmoiscripts/termux/`) don't include the helper and log with plain `echo`: `"==> 🤖 Termux: …"`, `"  → …"`, `✓` / `✗` / `⚠️`.
- **Standalone CLIs** (`home/dot_local/bin/executable_*`) are not templates, so they cannot include partials. They log with emoji-prefixed pt-BR `echo` (`✅`, `❌`, `⚠️`, `ℹ️`, `📦`, `🔐`, `🩺`).
- **Detection debug output** in `home/.chezmoi.yaml.tmpl:229-247` uses `writeToStdout` only when `stdinIsATTY`, so CI logs stay clean.
- **Never log secret values.** Tokens go only into request headers, never into stdout, stderr or URLs (`script_release_helpers:147-151`).

## Comments

- **Explain why and record decisions where they apply:**
- **Cite bug IDs from `docs/pontos-de-atencao.md`** (A4, A5, M2, M4, B7, REL-04) next to the fix, e.g. `# ~/.ollama/models e ~/.ollama/id_ed25519* são mantidos (M4)` at `linux/run_once_after_504-install-ollama.sh.tmpl:28-29`.
- **Template-only notes** go in Go comments so they never reach the output: `{{- /* … */ -}}`.
- **Documenting a bash library:** wrap the doc in `{{/* … */}}` so it doesn't render (`home/.chezmoitemplates/common/script_release_helpers:2-24`). Use `#` comments for runtime notes.
- **PowerShell:** line 1 is the file name, line 2 the purpose.
- **Self-name headers** (`# chezmoi: <file>`) must match the real file. `vps/run_once_after_532-install-camofox.sh.tmpl:3` names `…530-install-camofox…`.
- **Language:** comments are in pt-BR or English (both are common). `README.md` and `docs/` are pt-BR.
- Not applicable. For bash library functions, write a header comment with signature, behaviour and return contract:

## Function Design

- One script does one job (`README.md`, "Convenções").
- Long operational logic belongs in a standalone CLI split into banner sections: `home/dot_local/bin/executable_omniroute-sync` (1671 lines; CONFIGURAÇÃO, UTILITÁRIOS, PERMISSÕES, VALIDAÇÃO, SQLITE, EXPORT, DOCTOR, RESTORE, STATUS, MAIN). Embedded Python goes in heredocs with `${VAR@Q}` quoting (`home/dot_local/bin/executable_hermes-sync:78-112`).
- Keep guard logic to 3–4 lines. A rationale comment may precede it.
- Bash functions copy positional arguments into `local` names on their first lines.
- CLIs dispatch subcommands with `case "${1:-}" in export) … ;; push) … ;; *) print_usage; exit 1 ;; esac` (`executable_hermes-sync:301-337`, `executable_omniroute-sync:1610-1671`).
- PowerShell helpers take `param($msg)`.
- Bash functions print the result with `printf '%s'` (no trailing newline) and return 0 or 1 (`github_latest_tag`). Callers capture it with `$(…)`.
- Predicates return the test status directly: `container_healthy() { [[ "$(container_health_status)" == "healthy" ]]; }` (`executable_omniroute-sync:250-252`).
- `run_doctor` accumulates a `failed` flag and ends with `return "$failed"`.

## Module Design

- **Shared shell code** lives in `home/.chezmoitemplates/` and is inlined at render time with `{{ template "<scope>/<name>" . }}`. No helper library is installed on disk or `source`d at runtime.
- **Guards** are template-time conditions that render `exit 0`.
- **Package and tool lists** live in `home/.chezmoidata/` and are consumed with `range`, `index` and `hasKey`.
- **Unused partials** (do not depend on them without checking): `windows/script_windows_only`, `common/script_is_not_headless`, `common/caddyfile_hermes` (the last references a non-existent `.features.ai.hermes.*`).
- **`home/dot_zshrc.tmpl`** sources every `~/.zshrc.d/*.zsh` in glob order. Add shell features as new numbered modules; never edit `.zshrc` for them.
- **`home/.chezmoi.yaml.tmpl`** is the only place that computes environment data (`settings`, `dirs`, `features`, `gpg`, `pager`). It emits them through `data:` with `{{ $data | toYaml | indent 2 }}` (`:283-284`).
- **`home/private_dot_config/git/config.tmpl`** includes exactly one per-context `config.*.inc` file.
- **`home/.chezmoiignore.tmpl`** routes by platform: it excludes whole `.chezmoiscripts/<platform>/**` trees and target paths per OS, Termux, VPS, hostname (Omarchy) and workplace (Itau).

## Go Template Idioms

- **Env presence → bool:** `(env "CODESPACES" | not | not)` (`home/.chezmoi.yaml.tmpl:31`).
- **Avoid reassignment with nested `ternary`:** `$guiAvailable` is built as one expression (`home/.chezmoi.yaml.tmpl:110`).
- **Shell probes** run only on Linux, always end in `|| true`, and are skipped when `CHEZMOI_SKIP_SHELL_PROBES` is set (`home/.chezmoi.yaml.tmpl:73-97`). `output` and `lookPath` appear only in `home/.chezmoi.yaml.tmpl`.
- **sprig vocabulary in use:** `joinPath`, `include`, `decrypt`, `trim`, `lower`, `contains`, `hasPrefix`, `hasKey`, `index`, `ternary`, `default`, `concat`, `has`, `dict`, `printf`, `toJson`, `sha256sum`, `toYaml`, `indent`, `uniq`, `quote`, `replace`.
- **`run_onchange_` scripts must contain what they depend on**, either by ranging the data in the body (`linux/run_onchange_before_201-install-arch-packages.sh.tmpl:18`) or with a hash comment (`windows/run_onchange_before_201-install-winget-packages.ps1.tmpl:4`). `darwin/run_onchange_after_502-install-darwin-packages-homebrew.sh.tmpl` has a static body, so editing the Brewfile/Caskfile data does not re-trigger it.
- **Wrap a whole config file in a context `if`** when it only makes sense in that context: `home/dot_zshrc.d/504-zup.zsh.tmpl:1` (`{{- if eq .settings.workplace "Zup" -}}`), `home/dot_zshrc.d/termux.zsh.tmpl:1`.
- **`.chezmoidata` is global.** `home/.chezmoidata/vps/features.yaml` loads on every machine. Restrict behaviour with a guard (`workplace/script_is_vps`) or in `home/.chezmoiignore.tmpl`. The `.chezmoidata/…` lines in `home/.chezmoiignore.tmpl:6,14,21,36,50,140` have no effect.
- **Whole-script gating with `.chezmoiignore.tmpl`** wins over in-script guards: an ignored script never runs. VPS-specific exclusions are listed one per line with a reason comment (`home/.chezmoiignore.tmpl:39-80`).

## Secrets

- **Encryption is GPG only.** `home/.chezmoi.yaml.tmpl:290-295` sets `encryption: gpg`, a `gpg.recipient` key ID and `args: [--quiet]`. Do not introduce `age`.
- **Encrypted files** are named `encrypted_<attrs>_<name>.asc` (44 files). Add them with `chezmoi add --encrypt <target>`. Agents must never read, decrypt, edit or recreate `encrypted_*.asc` files.
- **Single-line keys** live in `home/dot_keys/encrypted_<name>-key.txt.asc` and are consumed by path:
- **Stack secrets:** each stack's `.env` is `encrypted_dot_env.asc` in the stack directory, consumed through `env_file: - .env` and `${VAR}` interpolation (`home/dot_local/opt/stacks/postgres/compose.yaml.tmpl:8-19`). Never inline values in compose.
- **Shell environment secrets** live in encrypted modules: `home/dot_zshrc.d/encrypted_300-ai-api-keys.zsh.asc`, `encrypted_403-instivo.zsh.asc`, `encrypted_404-zup-keys.zsh.asc`, `encrypted_405-github-keys.zsh.asc`. The plaintext `home/dot_zshrc.d/504-zup.zsh.tmpl` only maps `ZUP_*` variables to generic names (`export GITHUB_TOKEN=$ZUP_GITHUB_TOKEN`).
- **Hermes and OmniRoute state** is captured with `hermes-sync push` / `omniroute-sync push` (`chezmoi add --encrypt …`) and committed as `backup: update Hermes sync` / `backup: update OmniRoute sync`.
- **Never put a value in a commented example.** `home/dot_local/opt/stacks/camofox/compose.yaml.tmpl:22` holds a commented-out `PROXY_PASSWORD` entry with a plaintext literal; verify it is not a real credential. `home/AppData/Roaming/devin/mcp_config.json.tmpl:46-47` defines `IUCLICK_TOKEN` / `IUCLICK_COOKIES` as empty strings; fill them through `include … | decrypt`, never in plaintext.
- **Shared endpoints:** the OmniRoute base URL is a hardcoded public IP:port literal repeated in `home/dot_claude/settings.json.tmpl:7`, `home/private_dot_config/opencode/opencode.json.tmpl:19`, `home/dot_zshrc.d/604-openclaude.zsh.tmpl:116` and `home/dot_codex/private_config.toml.tmpl:13`. Don't add another copy; put shared endpoints in `.chezmoidata` (e.g. next to `home/.chezmoidata/omniroute.yaml`).

## Docker Compose

- **Images:** pin tags (`nousresearch/hermes-agent:v0.23.6`, `ghcr.io/open-webui/open-webui:v0.14.0`, `pgvector/pgvector:pg18`, `louislam/dockge:1`). `caddy:alpine` in `home/dot_local/opt/stacks/caddy/compose.yaml.tmpl:33` floats.
- **Service shape:** `container_name: <stack>`, `restart: unless-stopped`, named volumes declared as `<name>_data: null`.
- **Networks:** services reached through Caddy join the shared external `edge-network`. Backends such as `postgres` stay on their own network. Per-backend networks (`postgres-network`, `omniroute-network`, `hindsight-network`, `camofox-network`, …) are created by the owning stack with a fixed `name:`, e.g. `postgres-network` with `driver: bridge` (`home/dot_local/opt/stacks/postgres/compose.yaml.tmpl:53-59`). Consumer stacks declare those networks `external: true`.
- **Host paths** come from `{{ .chezmoi.homeDir }}`, ownership from `PUID={{ .chezmoi.uid }}` / `PGID={{ .chezmoi.gid }}` (`home/dot_local/opt/stacks/hermes/compose.yaml.tmpl:13-19`, `home/dot_local/opt/dockge/compose.yaml.tmpl:11-30`).
- **Container scripts** use POSIX `#!/bin/sh` + `set -eu` (`home/dot_local/opt/stacks/openknowledge/entrypoint.sh`) or `#!/bin/bash` + `set -e` (`home/dot_local/opt/stacks/postgres/init-databases.sh`).
- **Headers:** fix the header comment when you copy a compose file. `home/dot_local/opt/stacks/caddy/compose.yaml.tmpl:2` is titled "OmniRoute".

## Language

- `README.md`, `docs/*.md` and planning docs: pt-BR.
- Commit messages: English.
- Script log messages: English for new code; pt-BR survives in older scripts and in the CLIs.
- Comments: either language. Keep the language already used in the file.

## Commit Conventions

- **Format:** Conventional Commits, English, lowercase imperative subject. The scope is the service or tool:
- **Distribution over 1473 commits on `main`:** `chore` 618, `fix` 351, `feat` 261, `backup` 62, `docs` 53, `wip` 47, `refactor` 17, `test` 4. 37 subjects do not match `type(scope): …`, e.g. `teste`, `Update OmniRoute config`, merge commits, and multi-type prefixes such as `feat,fix(caddy): …`. Use exactly one type per commit.
- **Top scopes:** `hermes` 201, `omniroute` 152, `hindsight` 65, `vps` 24, `zup` 21, `camofox` 21, `synapse` 20, `git` 20, `caddy` 19.
- **`backup:`** is reserved for state snapshots produced by the sync CLIs (`home/dot_local/bin/executable_hermes-sync:309`, `home/dot_local/bin/executable_omniroute-sync:1645`, alias in `home/dot_zshrc.d/606-hermes.zsh.tmpl:27`).
- **GSD plan commits** use the plan ID as scope: `test(01-05): add 13 render regression checks and wire them into CI`, `docs(01-04): …`.
- **Branching:** work lands directly on `main`. The remote `origin` (Codeberg, `codeberg.org/fabiosouzadev/dotfiles`) has only `main`; tag `v1.0` and a local `backup-before-lf-fix` branch exist.
- **Signing:** the managed git config signs commits and tags (`commit.gpgsign = true`, `tag.gpgSign = true`, `home/private_dot_config/git/config.tmpl:27-36`).
- **Hygiene:** keep each commit's subject accurate to its diff. `ab483ce` (`chore: add personal memories`) also deleted the CI harness and planning docs (see `TESTING.md`).

## Deviations Not to Copy

| Location | Deviation | Do instead |
|---|---|---|
| `home/.chezmoiscripts/linux/run_once_after_527-install-delta.sh.tmpl:20` | `contains "arch"` misses EndeavourOS/CachyOS | `endeavouros` / `cachyos` test |
| `home/.chezmoiscripts/linux/run_once_before_224-compile-tmux.tmpl:35-36` | version via `curl \| grep \| sed` | `github_latest_tag tmux/tmux` |
| `home/.chezmoiscripts/linux/run_once_after_533-install-idea-community.sh.tmpl:69-73`, `home/.chezmoiscripts/darwin/run_once_after_530-install-idea-community.sh.tmpl:63-67` | inline GitHub API calls, `grep -oP` fallback, `Authorization: Bearer` sent even when `GITHUB_TOKEN` is empty | helper or `gh api`, header only when the token is set |
| `home/.chezmoiscripts/unix/run_onchange_after_605-clone-my-repos.sh.tmpl:47-59` | `clone_or_update` never pulls; prints "Pull failed" for existing repos | `git -C "$target" pull --ff-only` |
| `home/.chezmoiscripts/windows/run_once_after_530-install-idea-community.ps1.tmpl:160-161` | `else` branch calls `Write-Info`, which is only defined in the `if` branch | define helpers before the template branch |
| `home/.chezmoiscripts/linux/run_once_before_102-configure-swapfile-zram.sh.tmpl:9,11-16` | `script_is_not_vps` included twice plus an inline VPS check | one guard |
| `home/private_dot_config/git/config.tmpl:43-47` | malformed Go comment close | `{{- /* … */ -}}` |
| `home/.chezmoiignore.tmpl:102` | `.config/dusnt/**` typo | `.config/dunst/**` |
<!-- GSD:conventions-end -->

<!-- GSD:architecture-start source:ARCHITECTURE.md -->

## Architecture

## System Overview

```text

```

```text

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

- One source tree serves every machine. Differences live in data, template conditionals and ignore rules; there are no per-machine branches.
- Behavior keys off `.settings.osid` (54 uses), `.settings.workplace` (20), `.settings.vps` (19), `.chezmoi.os` (29) and `.settings.ephemeral`/`headless`/`termux`. `.settings.profile` is a derived label read in one place (`home/.chezmoiscripts/unix/run_onchange_after_605-clone-my-repos.sh.tmpl:116`).
- Lists live in `home/.chezmoidata/`; scripts and file templates iterate them with `range`, so a data edit changes the rendered script and re-triggers it.
- Secrets are GPG ciphertext in git (44 `encrypted_*.asc` files), decrypted by chezmoi at apply time; no password-manager template functions are used.
- VPS services are delivered as files; only Dockge is started by a script. Every other stack is started from Dockge or `docker compose up -d`.
- No CI workflow or test harness exists in the working tree (see Architectural Constraints).

## Layers

- Purpose: Turn the current machine into a fixed fact set.
- Location: `home/.chezmoi.yaml.tmpl`
- Contains: env-var probes (`:17-36`), hostname handling (`:39-47`), managed-host match (`:55-60`), WSL/container/SSH/TTY/GUI probes (`:63-110`), VPS detection (`:113-127`), Termux (`:130`), derived `ephemeral`/`headless`/`interactive` (`:133-139`), `osid` (`:143-146`), hardware hints (`:149-151`), `dirs` (`:155-167`), `features` (`:171-195`), `gpg.program` (`:205-213`), `pager` (`:216-221`), TTY debug print (`:229-247`), emitted `data` (`:250-284`), chezmoi settings (`:287-299`).
- Depends on: chezmoi built-ins (`.chezmoi.os`, `.chezmoi.osRelease`, `.chezmoi.hostname`, `.chezmoi.kernel`), `env`, `output`, `lookPath`, `stdinIsATTY`.
- Used by: every template, `home/.chezmoiignore.tmpl`, every guard.
- Purpose: Version-controlled lists and fixed flags, read on every chezmoi command.
- Location: `home/.chezmoidata/` (`ai_tools.yaml`, `idea.yaml`, `ollama.yaml`, `omniroute.yaml`, `repos.json`, `darwin/`, `linux/`, `linux/packages/`, `termux/`, `vps/`, `windows/`)
- Contains: `packages.*`, `fonts.*`, `linux.*.kernels`, `ai_tools.*`, `repos.*`, `termux.*`, `omniroute.*`, and `features.*` fragments.
- Depends on: nothing (plain YAML/JSON/TOML; cannot be templates).
- Used by: provisioning scripts, `home/private_dot_config/homebrew/*.tmpl`, `home/dot_zshrc.d/311-ollama.zsh.tmpl`, `home/dot_zshrc.d/termux.zsh.tmpl`.
- Purpose: Decide which target paths exist on this machine (coarse) and whether a rendered script does anything (fine).
- Location: `home/.chezmoiignore.tmpl`; guards in `home/.chezmoitemplates/{common,linux,darwin,windows,workplace}/`
- Contains: per-OS blocks (`.chezmoiignore.tmpl:4-30`), Termux (`:34-37`), VPS (`:41-80`), non-VPS (`:82-86`), `omarchy` host (`:90-135`), `Itau` workplace (`:138-185`); guards that render `exit 0`.
- Depends on: `.settings.*`, `.chezmoi.os`.
- Used by: chezmoi source-state reader; every script that includes a guard.
- Purpose: Install packages, toolchains, drivers and host services that files alone cannot express.
- Location: `home/.chezmoiscripts/linux/` (24), `unix/` (10), `darwin/` (5), `vps/` (4), `windows/` (4, PowerShell), `termux/` (3)
- Contains: `run_once_before_*` (17), `run_onchange_before_*` (4), `run_once_after_*` (24), `run_onchange_after_*` (5).
- Depends on: data layer, guards, `common/script_helper`, `common/script_release_helpers`, network access, `sudo` on unmanaged hosts.
- Used by: `chezmoi apply`.
- Purpose: Everything that lands in `~`.
- Location: `home/dot_*`, `home/private_*`, `home/AppData/`
- Contains: shell, app configs, AI-tool configs, SSH material, Hermes state, key files, VPS stack files, sync CLIs.
- Depends on: data layer (`.tmpl` files), GPG (`encrypted_*` files and `include … | decrypt` calls).
- Used by: the user's tools at runtime; the VPS stacks.
- Purpose: Pull upstream artifacts into `~/.config` without vendoring them.
- Location: `home/.chezmoiexternals/` (`atuin`, `git`, `i3`, `tmux`, `wallpapers` active; `firefox`, `icons` fully commented)
- Contains: `archive`, `file` and `git-repo` entries, `refreshPeriod = "168h"`; Linux-only and GUI-only conditions inside `i3.toml.tmpl:1`, `icons.toml.tmpl:1`, `wallpapers.toml.tmpl:1`.
- Depends on: network; `.settings` for conditions.
- Used by: `linux/run_onchange_after_506-install-fonts.sh.tmpl:47-62` (copies fonts shipped by the polybar/rofi externals).
- Purpose: Self-hosted AI gateway, agent, memory, knowledge base, chat, Matrix and monitoring.
- Location: `home/dot_local/opt/stacks/{caddy,camofox,hermes,hindsight,ollama,omniroute,openknowledge,openwebui,postgres,qdrant,redis,synapse,uptime-kuma}/`, `home/dot_local/opt/dockge/`
- Contains: one `compose.yaml.tmpl` per stack (templating limited to `.chezmoi.homeDir`/`uid`/`gid`), `encrypted_dot_env.asc` in 7 stacks, `Dockerfile` in `omniroute/` and `openknowledge/`, `postgres/init-databases.sh`, `synapse/data/`.
- Depends on: Docker Engine + compose plugin and a manually created `edge-network` on the VPS host.
- Used by: workstation AI-tool configs, Termux helpers, Hermes.
- Purpose: Wire workstation coding tools to the VPS gateway (OmniRoute) and/or the memory service (Hindsight).
- Location: `home/dot_claude/settings.json.tmpl`, `home/dot_codex/{auth.json.tmpl,private_config.toml.tmpl,omniroute.config.toml.tmpl}`, `home/dot_qwen/settings.json.tmpl`, `home/dot_hindsight/coding-agent.json.tmpl`, `home/private_dot_config/opencode/opencode.json.tmpl`, `home/AppData/Roaming/devin/mcp_config.json.tmpl`, `home/dot_zshrc.d/604-openclaude.zsh.tmpl`, `home/dot_zshrc.d/605-omniroute.zsh.tmpl`
- Contains: OmniRoute base URLs/keys (Claude Code, Codex, OpenCode, OpenClaude, Devin MCP); Hindsight hooks, plugin or local MCP entries (Claude Code, Codex, OpenCode, Qwen Code) backed by `~/.hindsight/coding-agent.json`, and a direct HTTPS MCP entry for Devin (`home/AppData/Roaming/devin/mcp_config.json.tmpl:19-26`); Qwen Code keeps its own `qwen-oauth` login (`home/dot_qwen/settings.json.tmpl:4`).
- Depends on: `home/dot_keys/encrypted_*.txt.asc`, VPS stacks being up.
- Used by: Claude Code, Codex, OpenCode, Qwen Code, OpenClaude, Devin, Hindsight coding-agent hooks.
- Purpose: Persist small, stable VPS runtime state (configs, `.env`, SQL exports, manifests) back into git.
- Location: `home/dot_local/bin/executable_hermes-sync`, `home/dot_local/bin/executable_omniroute-sync`
- Contains: `export | push | pull | status | doctor` (+ `fix-permissions` for OmniRoute).
- Depends on: `chezmoi add --encrypt`, `python3`, `sqlite3`, `docker`, `setfacl`.
- Used by: the operator on the VPS; alias `hermes-sync-push` (`home/dot_zshrc.d/606-hermes.zsh.tmpl:27`) also runs `git add/commit/push` in the source dir.

## Data Flow

### Primary Request Path: `chezmoi init` → `chezmoi apply`

### Machine and Profile Selection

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

### Shell Startup

### VPS Deployment Path

### VPS Request Path

### Reverse Sync (VPS → repo)

- Machine facts: `~/.config/chezmoi/chezmoi.yaml`, fixed at `chezmoi init`; chezmoi warns when `home/.chezmoi.yaml.tmpl` changes and `chezmoi init` must re-run.
- Script history: chezmoi persistent state (`scriptState` bucket), keyed by rendered-content hash.
- Desired state: git under `home/`; secrets as GPG ciphertext.
- Service runtime: Docker named volumes (`postgres_data`, `qdrant_data`, `redis-data`, `ollama_data`, `openwebui_data`, `openknowledge-data`, `caddy_data`, `caddy_config`) and bind mounts (`~/.hermes` → `/opt/data`, `~/.local/opt/stacks/omniroute/data` → `/app/data`, `~/.local/share/apps/dockge`, `~/.camofox/{profiles,cookies,traces}`, `synapse/data`). Only the sync-tool selections flow back into git.

## Key Abstractions

- Purpose: Booleans/strings describing the machine (`vps`, `ephemeral`, `headless`, `interactive`, `ci`, `wsl`, `termux`, `inContainer`, `ssh`, `tty`, `guiAvailable`, `osid`, `hostname`, `ismanaged`, `profile`, `workplace`, `username`, hardware hints).
- Examples: `home/.chezmoi.yaml.tmpl:250-276`
- Pattern: Init-time classification dict; read everywhere, never written by templates.
- Purpose: Switches combined from the classifier and data files.
- Examples: classifier keys `sudo`, `systemd`, `runtime`, `kernels`, `rtl8821ce`, `i3`, `niri`, `ollama.{install,mode}` (`home/.chezmoi.yaml.tmpl:180-195`); data keys `features.ai.*` (`home/.chezmoidata/ai_tools.yaml:1-7`), `features.ollama.*` (`home/.chezmoidata/ollama.yaml`), `features.idea.*` (`home/.chezmoidata/idea.yaml`), `features.repos.*` (`home/.chezmoidata/repos.json:2-8`), `features.{dockge,tailscale,hermes.*}` (`home/.chezmoidata/vps/features.yaml`).
- Pattern: Deep-merged namespace; classifier wins on key collisions. Data-file flags apply to every machine regardless of the data file's directory.
- Purpose: Make a rendered script a no-op where it does not apply.
- Examples: `home/.chezmoitemplates/common/script_is_not_ephemeral`, `common/script_is_not_headless`, `linux/script_linux_only`, `linux/script_arch_based_only`, `linux/script_ubuntu_only`, `darwin/script_darwin_only`, `windows/script_windows_only`, `workplace/script_is_vps`, `workplace/script_is_not_vps`, `workplace/script_is_zup`, `workplace/script_is_not_zup`, `workplace/script_is_instivo`
- Pattern: `{{ if <condition fails> }}exit 0{{ end }}` included near the top with `{{ template "<dir>/<name>" . }}`; valid in bash and PowerShell. Two alternates exist: wrap the body in `{{ if <flag> }}…{{ end }}` (`home/.chezmoiscripts/linux/run_once_before_100-install-linux-kernels.sh.tmpl:5,43`) or wrap the whole file including the shebang so it renders empty and chezmoi skips it (`home/.chezmoiscripts/unix/run_once_after_524-install-cursor-cli.sh.tmpl:1,18`).
- Purpose: Keep "what to install" in data and "how" in one loop.
- Examples: `home/.chezmoidata/ai_tools.yaml` + `home/.chezmoiscripts/unix/run_once_after_590-install-ai-tools.sh.tmpl:14-72`; `home/.chezmoidata/linux/packages/archlinux.yaml` + `home/.chezmoiscripts/linux/run_onchange_before_201-install-arch-packages.sh.tmpl:18-24`; `home/.chezmoidata/linux/packages/ubuntu.json` + `home/.chezmoiscripts/linux/run_onchange_before_202-install-ubuntu-packages.sh.tmpl`; `home/.chezmoidata/windows/packages.yaml` + `home/.chezmoiscripts/windows/run_onchange_before_201-install-winget-packages.ps1.tmpl`
- Pattern: `range` over a data list; per-entry `feature_flag` resolved against `features.ai.*`, optional `block_on_workplace`, `env`, `completions_cmd`; `run_onchange_` or content-hash `run_once_` makes edits re-run.
- Purpose: One secret value reusable by many templates.
- Examples: `home/dot_keys/encrypted_omniroute-key.txt.asc`, `encrypted_omniroute-key-zup.txt.asc`, `encrypted_hindsight-key.txt.asc`, `encrypted_wakatime-key.txt.asc`, `encrypted_bulk-metadata-edit-key.txt.asc`; Synapse-local equivalents in `home/dot_local/opt/stacks/synapse/encrypted_*-key.txt.asc`.
- Pattern: `{{ include (joinPath .chezmoi.sourceDir …) | decrypt | trim }}`.
- Purpose: One self-contained Compose project per service.
- Examples: `home/dot_local/opt/stacks/hindsight/{compose.yaml.tmpl,encrypted_dot_env.asc}`, `home/dot_local/opt/stacks/openknowledge/{compose.yaml.tmpl,Dockerfile,entrypoint.sh,secrets/}`
- Pattern: `container_name` = service DNS name; `expose` internally, Caddy publishes; dedicated network created by the owning stack (`name: <svc>-network`), consumers declare it `external: true`; secrets come from the decrypted `.env` (`env_file` and `${VAR}` interpolation) or Compose `secrets:`.
- Purpose: One concern per file under `~/.zshrc.d/`.
- Examples: `home/dot_zshrc.d/099-zshenv.zsh.tmpl`, `home/dot_zshrc.d/311-ollama.zsh.tmpl`, `home/dot_zshrc.d/encrypted_300-ai-api-keys.zsh.asc`
- Pattern: `NNN-name.zsh.tmpl`; number = load order; secrets in `encrypted_NNN-name.zsh.asc`.
- Purpose: Select identity/signing key/SSH command per context.
- Examples: `home/private_dot_config/git/config.tmpl:48-66` choosing `config.zup.inc`, `config.itau.inc`, `config.vps.inc` or `config.personal.inc`; `includeIf "gitdir:…"` for personal workspaces on Zup (`:51-56`).
- Pattern: base config + `[include]` chosen by `.settings.workplace` / `.settings.vps`.
- Purpose: Selective, encrypted backup of service state.
- Examples: `home/dot_local/bin/executable_hermes-sync`, `home/dot_local/bin/executable_omniroute-sync`
- Pattern: Bash dispatcher (`case "${1:-}"`) with embedded Python for SQLite export; `chezmoi add --encrypt`; prints the git commands to run.

## Entry Points

- Location: `README.md:17-35`
- Triggers: New machine.
- Responsibilities: Install chezmoi, clone, `init --apply`.
- Location: `home/.chezmoi.yaml.tmpl`
- Triggers: `chezmoi init` (and re-init after the template changes).
- Responsibilities: Classify the machine; write chezmoi config and data.
- Location: `home/` (whole source state)
- Triggers: `chezmoi apply`, `chezmoi update`, alias `vps-update` (`home/dot_zshrc.d/termux.zsh.tmpl:32`).
- Responsibilities: Filter, run scripts, write files, fetch externals.
- Location: `home/dot_zshrc.tmpl`, `home/dot_zshrc.d/`
- Triggers: Every zsh start (bash uses the standalone `home/dot_bashrc`).
- Responsibilities: Environment, plugins, aliases, secret exports.
- Location: `home/dot_local/opt/dockge/compose.yaml.tmpl`
- Triggers: `vps/run_once_after_505-install-dockge.sh.tmpl`; Dockge UI on host port 5001.
- Responsibilities: Start/stop stacks in `~/.local/opt/stacks`.
- Location: `home/dot_local/opt/stacks/caddy/Caddyfile.tmpl`
- Triggers: Inbound HTTP(S) on the VPS.
- Responsibilities: TLS, hostname routing, per-port plain-HTTP routing.
- Location: `home/dot_local/bin/executable_hermes-sync`, `home/dot_local/bin/executable_omniroute-sync`
- Triggers: Operator on the VPS (`hermes-sync-push`, `hermes-sync-pull` aliases in `home/dot_zshrc.d/606-hermes.zsh.tmpl:27-30`).
- Responsibilities: Export, encrypt-add, restore, doctor.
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

### Treating `.chezmoidata/<platform>/` as platform-scoped

### Machine-specific absolute paths in shared templates

### Hard-coded VPS address over plain HTTP

### `run_onchange_` script that does not embed its inputs

### Referencing source-state names outside the source tree

### Enabling units the repo does not ship

### Two deployment modes for the same service

### Orphan artifacts that look live

## Error Handling

- Bash scripts get `set -euo pipefail` from `home/.chezmoitemplates/common/script_helper:1`; many also declare it directly. Termux scripts declare it themselves and use plain `echo`.
- PowerShell scripts set `$ErrorActionPreference = 'Stop'` and continue past per-package failures by checking `$LASTEXITCODE` and warning (`home/.chezmoiscripts/windows/run_onchange_before_201-install-winget-packages.ps1.tmpl:7,33-38`).
- A non-zero exit stops the apply; a failed `run_once_` is not recorded and re-runs next time.
- Optional host steps are suffixed `|| true` (`systemctl`, `ufw`, `zramctl`), e.g. `home/.chezmoiscripts/vps/run_once_after_530-install-caddy.sh.tmpl:27-28`.
- Release helpers validate tags with a regex and verify the jq fallback by SHA-256 (`home/.chezmoitemplates/common/script_release_helpers:101-119,172-176`). `github_latest_tag` returns 0 with empty output on network failure (`:157-160`), so callers' `|| exit 1` does not fire; check for an empty tag.
- Idempotency is per script: `command -v <tool>` short-circuits (`home/.chezmoiscripts/unix/run_once_after_536-install-atuin.sh.tmpl:11-15`), while some scripts delete and rebuild (`linux/206` removes `~/.fzf`; `unix/503` runs `mise implode`; `linux/223`/`224` remove previous builds).
- Errors in `home/.chezmoiignore.tmpl`, `home/.chezmoiexternals/*.toml.tmpl` or `home/.chezmoidata/` surface while chezmoi reads the source state, before any change. Errors in a file or script template (undefined key, failed `decrypt`) stop the apply at that entry; entries earlier in target-path order are already applied. Preview with `chezmoi diff` first.

## Cross-Cutting Concerns

- Encrypted targets (decrypted to `~`): `home/dot_zshrc.d/encrypted_{300,403,404,405}-*.zsh.asc`, `home/private_dot_ssh/encrypted_private_*`, `home/dot_aws/encrypted_private_credentials.asc`, `home/private_dot_coderabbit/encrypted_private_auth.json.asc`, `home/private_dot_zup-worker/encrypted_token.txt.asc`, `home/private_dot_config/glab-cli/encrypted_zup_token.txt.asc`, `home/dot_hermes/encrypted_private_*.asc`, `home/dot_camofox/cookies/encrypted_linkedin.txt.asc`, stack `encrypted_dot_env.asc` files, Synapse keys, OpenKnowledge deploy key, OmniRoute restore files.
- Templated (render-time `include … | decrypt`): `env.ANTHROPIC_AUTH_TOKEN` in `home/dot_claude/settings.json.tmpl:8`; `OPENAI_API_KEY` in `home/dot_codex/auth.json.tmpl:6`; `apiToken` in `home/dot_hindsight/coding-agent.json.tmpl:5`; `provider.omniroute.options.apiKey` in `home/private_dot_config/opencode/opencode.json.tmpl:20`; MCP `Authorization` headers and `oauthClientId` in `home/AppData/Roaming/devin/mcp_config.json.tmpl:22,31,55`; `OMNIROUTE_API_KEY` in `home/dot_zshrc.d/605-omniroute.zsh.tmpl:7`; `OPENAI_API_KEY` in `home/dot_zshrc.d/604-openclaude.zsh.tmpl:117`; `api_key` in `home/private_dot_wakatime.cfg.tmpl:3`; `token` in `home/private_dot_config/glab-cli/private_config.yml.tmpl:78`; `database.args.password`, `registration_shared_secret`, `macaroon_secret_key`, `form_secret` in `home/dot_local/opt/stacks/synapse/data/homeserver.yaml.tmpl:41,59,62,63`.
- Runtime env references (resolved by the service from a decrypted `.env`): `${HINDSIGHT_API_TENANT_API_KEY}`, `${HINDSIGHT_POSTGRES_PASSWORD}`, `${HINDSIGHT_LLM_API_KEY}`, `${HINDSIGHT_API_MCP_AUTH_TOKEN}` (`home/dot_local/opt/stacks/hindsight/compose.yaml.tmpl:26,36,49,72`); `${POSTGRES_ADMIN_PASSWORD}`, `${SYNAPSE_POSTGRES_PASSWORD}` (`home/dot_local/opt/stacks/postgres/compose.yaml.tmpl:15-19`); `${QDRANT_API_KEY}` (`omniroute/compose.yaml.tmpl:50`); `${QDRANT__SERVICE__API_KEY}` (`qdrant/compose.yaml.tmpl:17`); `${OMNIROUTE_API_KEY}`, `${COMPOSIO_API_KEY}`, `${HINDSIGHT_API_MCP_AUTH_TOKEN}` in `home/dot_hermes/config.yaml.tmpl:421,1741,1747,1752`; Compose `secrets:` `codeberg_deploy_key`/`codeberg_known_hosts` (`home/dot_local/opt/stacks/openknowledge/compose.yaml.tmpl:25-42`).
- Plaintext: a pattern scan found no uncommented credential literals (matches are commented examples only).
- Permissions: `home/dot_keys/` and the stack `encrypted_dot_env.asc`/`encrypted_*-key.txt.asc` files lack `private_`, so their decrypted targets get default (umask) permissions; the `encrypted_private_*` files get 0600.

<!-- GSD:architecture-end -->

<!-- GSD:skills-start source:skills/ -->

## Project Skills

No project skills found. Add skills to any of: `.claude/skills/`, `.agents/skills/`, `.cursor/skills/`, `.github/skills/`, or `.codex/skills/` with a `SKILL.md` index file.
<!-- GSD:skills-end -->

<!-- GSD:workflow-start source:GSD defaults -->

## GSD Workflow Enforcement

Before using Edit, Write, or other file-changing tools, start work through a GSD command so planning artifacts and execution context stay in sync.

Use these entry points:
- `/gsd-fast` for a trivial task inline, with no subagents and no PLAN.md
- `/gsd-quick` for small fixes, doc updates, and ad-hoc tasks
- `/gsd-debug` for investigation and bug fixing
- `/gsd-execute-phase` for planned phase work

Do not make direct repo edits outside a GSD workflow unless the user explicitly asks to bypass it.
<!-- GSD:workflow-end -->

<!-- GSD:profile-start -->

## Developer Profile

> Profile not yet configured. Run `/gsd-profile-user` to generate your developer profile.
> This section is managed by `generate-claude-profile` -- do not edit manually.
<!-- GSD:profile-end -->

## Notas do repositório

Mantidas à mão, fora das seções geradas pelo GSD.

- **Segredos:** nunca ler, imprimir ou copiar valores de segredo. Atualização do usuário em 2026-12-10 sobre a regra de `encrypted_*.asc` acima: o agente pode cifrar ou recriptografar com comandos que não exibem o conteúdo, com confirmação do usuário a cada vez.
- **Fim de linha no Windows:** ferramentas de escrita gravam CRLF na cópia de trabalho. Depois de gravar, conferir `git ls-files --eol <arquivo>` (`w/lf`) e corrigir com `sed -i 's/\r$//' <arquivo>`.
- **Commits:** nunca `git add .` ou `git add -A` no source dir; adicionar só os caminhos alterados. Foi assim que o commit `ab483ce` apagou o CI e o planejamento do ciclo 1.
- **Verificação (sem CI neste ciclo):** `chezmoi apply --dry-run --verbose`, `chezmoi execute-template < arquivo.tmpl` (nunca em templates que usam `decrypt`, para não exibir segredos) e `docker compose -f <compose renderizado> config -q`.
- **Rede corporativa:** a API do GitHub estoura o limite anônimo no IP de saída; para descobrir versões, usar `GITHUB_TOKEN` ou os redirects `https://github.com/<repo>/releases/latest`. Gravações no Hindsight podem voltar 403 pelo proxy; repetir de outra rede.
- **Memória do projeto:** o usuário usa o Hindsight neste repositório (banco `coding-agent::chezmoi`, MCP `hindsight`).
