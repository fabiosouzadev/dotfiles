---
last_mapped_commit: ab483ce027207e84d14b08cbf8c1d2e505e6e81c
last_mapped_at: 2026-12-10
---
# Coding Conventions

**Analysis Date:** 2026-12-10

Scope: the chezmoi source state under `home/` (`.chezmoiroot` contains `home`). Code in scope:

- Go `text/template` + sprig in 141 `*.tmpl` files (81 contain template actions, 60 are static)
- Bash: 46 bootstrap scripts in `home/.chezmoiscripts/`, 2 standalone CLIs in `home/dot_local/bin/`
- Zsh modules in `home/dot_zshrc.d/`
- PowerShell: 4 scripts in `home/.chezmoiscripts/windows/`
- YAML / JSON / TOML data in `home/.chezmoidata/`
- Docker Compose stacks in `home/dot_local/opt/`

`README.md` and `docs/` (pt-BR) sit outside the source state and are never applied to `$HOME`.

## Naming Patterns

**Files:**

chezmoi attributes in use. Combine them in the order chezmoi requires (`encrypted_` → `private_` → `readonly_` → `empty_`/`executable_` → `dot_`/`literal_`), e.g. `home/dot_hermes/encrypted_private_dot_env.asc`, `home/private_dot_ssh/encrypted_private_readonly_ssh-key-oracle-dev-2.key.asc`.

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
  - The platform directory sets where a script applies: `linux/`, `darwin/`, `windows/`, `termux/`, `vps/`, `unix/` (Linux + macOS). `home/.chezmoiignore.tmpl` drops whole directories per machine.
  - `NNN` ranges (`README.md`, "Faixas de numeração dos scripts"): `099–199` base system (kernels, swap, drivers, paru, Termux base), `200–299` system packages and core tools, `500–599` runtimes and tools, `600–699` post-configuration (repo clone, VPN).
  - Verbs: `install`, `configure`, `compile`, `init`, `clone`.
  - New scripts always end in `.sh.tmpl` or `.ps1.tmpl`. Three legacy names lack `.sh`: `home/.chezmoiscripts/linux/run_once_before_104-install-cirrus-driver-for-macbook.tmpl`, `.../linux/run_once_before_223-compile-nvim.tmpl`, `.../linux/run_once_before_224-compile-tmux.tmpl`.
  - Numbers repeat across directories (`505` = `vps/…install-dockge` and `linux/…install-ollama-models`; `528` and `530` appear in several platform dirs). Do not rely on the number to order work across platform directories. Each script checks its own prerequisites with `command -v`.
- **Shared partials:** `home/.chezmoitemplates/<scope>/script_<condition>`, no file extension. Scopes: `common/`, `linux/`, `darwin/`, `windows/`, `workplace/`. Guard names follow `script_<os>_only`, `script_is_<context>`, `script_is_not_<context>`.
- **Zsh modules:** `home/dot_zshrc.d/NNN-<topic>.zsh.tmpl`. Always use `.tmpl`, even for static modules (10 of them are static). Secret modules are named `encrypted_NNN-<topic>.zsh.asc`.
  - Number groups: `099` env, `1xx` shell base (zinit, history, fzf, keybindings, vi-mode), `2xx` aliases/atuin, `3xx` integrations and API-key modules, `4xx` per-context keys, `5xx` work, `6xx` AI tools, `999` compinit (last).
  - `home/dot_zshrc.d/termux.zsh.tmpl` has no number, so it loads after `999` (`home/dot_zshrc.tmpl:8` sources `*.zsh` in glob order).
- **Data:**
  - Cross-platform topics get one file each at the `home/.chezmoidata/` root: `ai_tools.yaml`, `idea.yaml`, `ollama.yaml`, `omniroute.yaml`, `repos.json`.
  - Everything else goes in platform subdirectories: `linux/packages/archlinux.yaml`, `linux/packages/ubuntu.json`, `linux/linux.wm.json`, `windows/packages.yaml`, `darwin/packages.toml`, `termux/data.yaml`, `vps/features.yaml`.
  - Use the same format (YAML, JSON or TOML) as the neighbouring file.
- **Externals:** one TOML per upstream group, `home/.chezmoiexternals/<topic>.toml.tmpl` (`atuin`, `git`, `i3`, `tmux`, `wallpapers`). `firefox` and `icons` are fully commented out.
- **Per-context config includes:** `home/private_dot_config/git/config.<context>.inc.tmpl` (`personal`, `personal-ssh`, `vps`, `zup`, `itau`, `agents`), selected in `home/private_dot_config/git/config.tmpl:48-66`.
- **VPS stacks:**
  - `home/dot_local/opt/stacks/<stack>/compose.yaml.tmpl`, plus `encrypted_dot_env.asc` and optional `Dockerfile`, `data/`, `restore/`. Dockge lives in `home/dot_local/opt/dockge/`.
  - Compose files are always `.tmpl`, even though only 4 of the 14 use template actions.
- **Files that contain literal `{{ … }}` must not be `.tmpl`.** `home/dot_local/bin/executable_omniroute-sync:236-248` runs `docker inspect --format '{{.State.Running}}'` and is a plain file. The repo uses no `{{ "{{" }}` escapes and no `chezmoi:template:left-delimiter` directives.

**Functions:**
- Bash functions are `snake_case` and start with a verb:
  - `info` / `warn` / `error` / `success` (`home/.chezmoitemplates/common/script_helper`)
  - `require_jq` / `github_latest_tag` / `gitlab_latest_tag` (`home/.chezmoitemplates/common/script_release_helpers`)
  - `detect_arch` (`home/.chezmoiscripts/linux/run_once_after_533-install-idea-community.sh.tmpl:40`)
  - `clone_or_update` (`home/.chezmoiscripts/unix/run_onchange_after_605-clone-my-repos.sh.tmpl:47`)
- The standalone CLIs (`home/dot_local/bin/executable_hermes-sync`, `home/dot_local/bin/executable_omniroute-sync`) share a function layout:
  - `require_cmd`, `source_root`, `print_usage`
  - one `run_<subcommand>` per subcommand (`run_export`, `run_pull`, `run_status`, `run_doctor`)
  - predicates such as `container_exists`, `container_running`, `container_healthy`
  - checks such as `check_runtime_directory`, `check_db_files`
- PowerShell: approved `Verb-Noun` helpers declared at the top of every script: `Write-Info`, `Write-Ok`, `Write-Warn`, `Write-Err` (`home/.chezmoiscripts/windows/run_once_after_528-install-glab.ps1.tmpl:8-11`).
- Template partials are addressed by path: `{{ template "common/script_helper" . }}`. The only `define` (`caddyfile/hermes` in `home/.chezmoitemplates/common/caddyfile_hermes`) is not used anywhere.

**Variables:**
- **Bash globals and constants:** `UPPER_SNAKE_CASE`. When a script handles a single tool, prefix with the tool name: `LG_TAG`, `LG_VERSION`, `LG_FILE` (`home/.chezmoiscripts/unix/run_once_after_529-install-lazygit.sh.tmpl:38-44`); likewise `GLAB_*`, `DELTA_*`, `TMUX_*`.
- **Bash function locals:** `local lower_snake`, declared at the top of the function and assigned from positional arguments: `local repo="$1"` (`home/.chezmoitemplates/common/script_release_helpers:137`).
- **Optional environment under `set -u`:** read it with a default, e.g. `"${GITHUB_TOKEN:-}"`, `"${TERMUX_VERSION:-}"`. Overridable settings get a default too: `OMNIROUTE_HOME="${OMNIROUTE_HOME:-${HOME}/.local/opt/stacks/omniroute}"` (`home/dot_local/bin/executable_omniroute-sync:75`).
- **Temporary directories:** name them `TMP_DIR` (`home/.chezmoiscripts/linux/run_once_after_533-install-idea-community.sh.tmpl:97`). Do not copy `unix/run_once_after_528-install-glab`, `…529-install-lazygit` and `…536-install-atuin`: they assign `TMPDIR=$(mktemp -d)`, which overwrites the standard variable for child processes.
- **PowerShell:** `PascalCase` for script-level values (`$Repo`, `$InstallBase`, `$BinDir`, `$TmpDir`), `camelCase` for locals (`$zipPath`, `$userPath`, `$pkgName`).
- **Go template variables:** `camelCase` (`$featureEnabled`, `$guiAvailable`, `$isVps`, `$wmName`, `$archPackages`). Exception: the secret-path snippet uses `$omniroute_key` / `$hindsight_key` (`home/dot_claude/settings.json.tmpl:1-4`); keep that name when you copy the snippet.
- **Data keys:**
  - `.features.*` and `.chezmoidata` records use `snake_case` (`background_services`, `coding_assistants`, `feature_flag`, `completions_cmd`, `block_on_workplace`, `keyring_path`). Use `snake_case` for new data keys.
  - `.settings.*` mixes camelCase (`devContainer`, `guiAvailable`, `inContainer`) with legacy lowercase (`osid`, `ismanaged`, `linuxonmac`). Keep the existing names.
  - `aur-packages` in `home/.chezmoidata/linux/linux.wm.json` is kebab-case, so it must be read with `index . "aur-packages"`.

**Types:**

Data schema exposed to templates (inspect on a machine with `chezmoi data`):
- **`.settings.*`:** environment facts computed in `home/.chezmoi.yaml.tmpl:250-276`.
  - Booleans: `vps`, `ephemeral`, `headless`, `interactive`, `ci`, `codespaces`, `devContainer`, `gitpod`, `replit`, `inContainer`, `ssh`, `tty`, `guiAvailable`, `wsl`, `termux`, `linuxonmac`, `ismanaged`, `dell3530`, `dell3520`.
  - Strings: `osid` (`<os>`, or `linux-<osRelease.id>` such as `linux-endeavouros`), `profile` (`personal|work|vps`), `workplace` (`""|Zup|Itau`), `hostname`, `username`.
- **`.dirs.*`:** forward-slash paths `local`, `src`, `bin`, `workspaces.{prefix,personal,others,work,zup}` (`home/.chezmoi.yaml.tmpl:155-167`).
- **`.features.<name>`:** maps with an `enabled` or `install` boolean plus extra fields. chezmoi deep-merges two sources:
  - Computed in `home/.chezmoi.yaml.tmpl:180-195`: `sudo`, `systemd`, `runtime.background_services`, `kernels`, `rtl8821ce`, `i3`, `niri`, `ollama.{install,mode}`.
  - Static in `.chezmoidata`: `ai.*` (`ai_tools.yaml`), `idea.*`, `ollama.{version,path,environments,localmodels,models}`, `repos.*`, and `dockge`, `tailscale`, `hermes.*` (`vps/features.yaml`).
- **`.gpg.program`, `.pager`:** scalars.
- **Lists and records:**
  - `.packages.<os>.<distro|manager>.*`; on macOS `.packages.homebrew.*` and `.packages.macports`
  - `.fonts.<os>.*`
  - `.ai_tools.{npm,curl,github}[]` with `name`, `package` or `url`, `feature_flag`, and optional `env`, `shell`, `completions_cmd`, `block_on_workplace`
  - `.repos.*`, `.termux.*`, `.omniroute.install.*`
- Put static flags in `.chezmoidata`. Only values derived from the environment belong in `home/.chezmoi.yaml.tmpl`, because every new key there needs `chezmoi init` on every machine before the next apply (rationale in `home/.chezmoitemplates/linux/script_arch_based_only:13-16`).

## Code Style

**Formatting:**
- **No tooling:** the repo has no formatter or editor config (no `.editorconfig`, `.shellcheckrc`, prettier or yamllint files).
- **Line endings:** LF everywhere. `.gitattributes` sets `* text=auto eol=lf`, and every tracked text file reports `i/lf w/lf`. chezmoi applies the working copy, not the index, so on Windows check each new file with `git ls-files --eol <file>` (expect `w/lf`).
- **Template whitespace:** use `{{-` / `-}}` on lines that contain only logic, and indent nested logic *inside* the delimiters so the rendered output stays flush left:

```text
{{- if eq .chezmoi.os "darwin" -}}
{{-   $hostname = output "scutil" "--get" "LocalHostName" | trim -}}
{{- else if eq $hostname "docker" "podman" -}}
{{-   $hostname = output "sh" "-c" "hostname 2>/dev/null || echo" | trim | default $hostname -}}
{{- end -}}
```

  Source: `home/.chezmoi.yaml.tmpl:42-46`; deeper nesting in `home/.chezmoiscripts/linux/run_once_before_216-install-wm.sh.tmpl:16-59`.
- **`if` spacing:** write `{{ if .x }}` with a space after `if`. Three files use `{{ if.settings.osid … }}`, which renders but is inconsistent: `home/.chezmoiscripts/linux/run_once_before_199-install-paru.sh.tmpl:7`, `.../linux/run_once_before_100-install-linux-kernels.sh.tmpl:11`, `home/dot_zshrc.d/200-aliases.zsh.tmpl:13`.
- **Shell indentation:** match the file you edit: 4 spaces in the release-download scripts (`home/.chezmoiscripts/unix/run_once_after_529-install-lazygit.sh.tmpl`), 2 spaces in `home/.chezmoitemplates/common/script_release_helpers`.
- **Quoting:** quote every expansion (`"$HOME/.local/bin"`, `"$(whoami)"`). Single-quote `trap` bodies: `trap 'rm -rf "$TMP_DIR"' EXIT`.
- **Distro tests:**
  - Arch family: `or (.settings.osid | lower | contains "endeavouros") (.settings.osid | lower | contains "cachyos")`
  - Ubuntu: `.settings.osid | lower | contains "ubuntu"`
  - OS: `eq .chezmoi.os "darwin"`
  - `contains "arch"` matches only pure Arch (`linux-arch`). Because of that, `home/.chezmoiscripts/linux/run_once_after_527-install-delta.sh.tmpl:20` falls through to the GitHub-release branch on EndeavourOS and CachyOS.
- **Modelines:** end each file with one:
  - `# vim: filetype=bash` (scripts and zsh modules)
  - `# vim: filetype=ps1`
  - `# vim: filetype=toml` (externals)
  - `# vim: filetype=yaml` (`home/.chezmoi.yaml.tmpl:302`)
  - often preceded by `# -*-mode:sh-*- vim:ft=sh.gotexttmpl`
- **Section banners:** follow the style of the file type:
  - Bash scripts: `# ----------------------------`, or numbered `# --- N. Title ---` (`home/.chezmoiscripts/linux/run_once_before_102-configure-swapfile-zram.sh.tmpl`)
  - PowerShell: `# ── Title ───…`
  - Zsh modules: `## ═══…`
  - CLIs: `#####…` with an uppercase pt-BR title (`home/dot_local/bin/executable_omniroute-sync:57-59`)
  - Compose: `# ====…`

**Linting:**
- **No local enforcement:** there is no linter config, no pre-commit config and no active git hook (`.git/hooks` holds only samples; `core.hooksPath` is unset).
- **Shellcheck standard:** the repo's lint rule is `shellcheck --shell=bash --severity=warning --format=gcc`, run on the **rendered** script and defined in `ci/render.sh` (recoverable from `ab483ce^`, see `TESTING.md`). Template sources are never shellchecked directly.
  - Keep every rendered branch warning-free. For example, quote command substitutions: an unquoted `$(whoami)` triggers SC2046, which is the shellcheck mutation used in `ab483ce^:ci/self-test.sh`.
  - Shellcheck runs only on rendered `.chezmoiscripts/*` (non-PowerShell) and `*.sh` targets.
- **No lint rule at all:** PowerShell, zsh modules and non-`.tmpl` files.

## Import Organization

**Order:**

Partial and block order at the top of a bash script in `home/.chezmoiscripts/`:
1. `#!/usr/bin/env bash` on line 1, optionally followed by `# vim: filetype=bash` and a one-line purpose comment.
2. `set -euo pipefail`. It is explicit in 32 of the 46 bash scripts; `common/script_helper` sets it in the rest.
3. Environment guards:
   - `common/script_is_not_ephemeral`
   - `workplace/script_is_not_zup` or `workplace/script_is_zup`
   - then the platform guard: `linux/script_linux_only`, `linux/script_arch_based_only`, `linux/script_ubuntu_only` or `darwin/script_darwin_only`
4. `common/script_helper` (strict mode plus `info` / `warn` / `error` / `success`).
5. `common/script_release_helpers`, when the script looks up release versions (it needs the helper).
6. `workplace/script_is_vps` / `workplace/script_is_not_vps`. These must come after the helper because they call `info`.
7. A feature-flag block that logs a skip message and exits 0.
8. The body: idempotency check → work → verification → `success`.
9. The modeline.

Canonical file, `home/.chezmoiscripts/vps/run_once_after_531-install-agentmemory.sh.tmpl`:

```bash
#!/usr/bin/env bash
# vim: filetype=bash
# chezmoi: run_once_after_531-install-agentmemory.sh.tmpl
# Instala agentmemory — persistent memory server for AI coding agents

set -euo pipefail

{{ template "common/script_is_not_ephemeral" . }}
{{ template "linux/script_linux_only" . }}
{{ template "common/script_helper" . }}
{{ template "workplace/script_is_vps" . }}

{{ if or (not .features.hermes.enabled) (not .features.hermes.agentmemory.enabled) }}
info ">> Agentmemory: not needed, skipping <<"
exit 0
{{ end }}

if command -v agentmemory &> /dev/null; then
    info "Agentmemory already installed, skipping."
    exit 0
fi

info ">> Installing agentmemory (npm global) <<"
npm install -g @agentmemory/agentmemory

systemctl --user daemon-reload
systemctl --user enable --now agentmemory.service || true

success "Agentmemory installed and service started."
```

Guard partials render `exit 0` at template time. The guard logic itself is 3–4 lines; a rationale comment may precede it:

```text
{{ if not (.settings.vps) }}
info "❌ >> VPS not detected, skipping installation <<"
exit 0
{{ end }}
```

(`home/.chezmoitemplates/workplace/script_is_vps`)

Partial usage across `home/**/*.tmpl`:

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

Alternative gating: wrap the whole script in a flag so it renders empty, and chezmoi skips it. `home/.chezmoiscripts/unix/run_once_after_524-install-cursor-cli.sh.tmpl:1` puts `{{ if .features.ai.coding_assistants -}}` before the shebang.

PowerShell scripts (`home/.chezmoiscripts/windows/`) follow this layout:
1. Line 1 `# <file name>`, line 2 a purpose comment.
2. For `run_onchange_` scripts, a `# Hash: {{ .packages.windows.<mgr> | toJson | sha256sum }}` comment.
3. The template gate.
4. `$ErrorActionPreference = 'Stop'`.
5. The `Write-*` helpers.
6. The body.
7. `# vim: filetype=ps1`.

They rely on `home/.chezmoiignore.tmpl` instead of `windows/script_windows_only`. `workplace/script_is_zup` also works in PowerShell because it renders a plain `exit 0`.

**Path Aliases:**

Use template data instead of literal paths:
- `.chezmoi.homeDir`, `.chezmoi.sourceDir` (= `<repo>/home`), `.chezmoi.uid` / `.chezmoi.gid` (for compose `PUID`/`PGID`, `home/dot_local/opt/stacks/hermes/compose.yaml.tmpl:13-19`), `.dirs.local|bin|src`, `.dirs.workspaces.*`.
- Build paths with `joinPath`. For values also used on Windows, normalise separators with `| replace "\\" "/"` (`home/.chezmoi.yaml.tmpl:156-165`).
- Inside `range`, reach root data through `$` (`$.features.ai.harness`, `{{ template "common/script_validate_completions_path" $ }}`). Capture `.chezmoi` before the loop: `{{- $chezmoi := .chezmoi -}}` (`home/.chezmoiscripts/unix/run_once_after_590-install-ai-tools.sh.tmpl:10,64`).
- Refer to **target** paths, never source names. `home/.chezmoiscripts/termux/run_once_after_100-termux-ssh-setup.sh.tmpl:11` and `home/.chezmoidata/termux/data.yaml:30` point at `~/.ssh/private_readonly_ssh-key-oracle-dev-2.key`, but chezmoi writes that key to `~/.ssh/ssh-key-oracle-dev-2.key`.
- Do not copy these hardcoded absolute paths: `home/AppData/Roaming/devin/mcp_config.json.tmpl:9` (a Windows user-profile path) and `home/dot_local/opt/dockge/compose.yaml.tmpl:24` (`/home/ubuntu/.hermes`).

## Error Handling

**Patterns:**
- **Strict mode:** every bash script runs under `set -euo pipefail`, either explicitly or through `common/script_helper`. The 3 Termux scripts do not include the helper and set it explicitly. Under `set -u`, reference only variables the script defines itself: `home/.chezmoiscripts/unix/run_onchange_after_605-clone-my-repos.sh.tmpl:19,39` reads `$BREW_DIR`, which is never set in that script.
- **A script that does not apply exits 0.** Guards render `exit 0`. Feature flags log first, then exit:

```bash
{{ if not .features.tailscale.enabled }}
info ">> Tailscale config: feature flag disabled, skipping <<"
exit 0
{{ end }}
```

  (`home/.chezmoiscripts/unix/run_once_after_556-configure-tailscale.sh.tmpl:10-13`)
- **Idempotency before side effects:**
  - Skip if the tool exists: `if command -v lazygit &> /dev/null; then … exit 0; fi` (`unix/run_once_after_529-install-lazygit.sh.tmpl:11-15`).
  - Directory checks: `[[ -d "$INSTALL_DIR" ]]`.
  - `grep -q` before appending to system files (`linux/run_once_before_204-init-zsh.sh.tmpl:24,43`, `linux/run_once_before_102-configure-swapfile-zram.sh.tmpl:88-90`).
  - Package managers: `pacman --needed`; for apt, `dpkg -l | grep -q "^ii  <pkg> "` (`linux/run_onchange_before_202-install-ubuntu-packages.sh.tmpl:58`).
  - `run_once_` scripts run again whenever their rendered content changes, including through data they `range` over, so they must stay idempotent.
- **Required steps fail loudly** with `error "…"` followed by `exit 1`: unsupported architecture, failed download, missing dependency. Example: `linux/run_once_after_504-install-ollama.sh.tmpl:35-38` exits when `zstd` is missing and says how to install it.
- **`|| true` is only for optional steps:** `systemctl --user enable --now agentmemory.service || true`, `sudo ufw allow 80/tcp || true`, `sudo swapoff -a || true`.
- **Helper failures propagate:** helpers print to stderr and return non-zero; callers chain `|| exit 1`, e.g. `LG_TAG=$(github_latest_tag jesseduffield/lazygit) || exit 1`.
  - Caveat: `github_latest_tag` returns **0** with empty output when `curl` fails (`home/.chezmoitemplates/common/script_release_helpers:157-160`), while `gitlab_latest_tag` returns 1. Check for an empty tag (`[ -n "$TAG" ]`) whenever a tag is mandatory.
  - Validate any tag before putting it in a URL: `^v?[0-9]+(\.[0-9]+){1,3}([-+][0-9A-Za-z.-]+)?$` (`script_release_helpers:172-176`).
- **Cleanup on exit:** `TMP_DIR=$(mktemp -d)` followed by `trap 'rm -rf "$TMP_DIR"' EXIT`.
- **Back up before editing system files:** `BACKUP_FILE="${GRUB_FILE}.bak_$(date +%Y%m%d%H%M%S)"` (`linux/run_once_before_102-configure-swapfile-zram.sh.tmpl:140-142`).
  - OmniRoute restore does backup → import → `integrity_check`, then `restore_previous_database || true` on failure (`home/dot_local/bin/executable_omniroute-sync:1346-1389`).
- **Verify pinned downloads:** `require_jq` downloads jq 1.8.2 and compares its SHA-256 before `chmod +x` (`script_release_helpers:89-119`).
- **Error messages include the fix:** `check_db_files` prints `Execute: omniroute-sync fix-permissions` (`executable_omniroute-sync:521-575`).
- **PowerShell:**
  - All 4 scripts set `$ErrorActionPreference = 'Stop'`.
  - Fetches are wrapped in `try { … } catch { Write-Err $_.Exception.Message; exit 1 }`.
  - Temp-dir cleanup is in `try { … } finally { Remove-Item $TmpDir -Recurse -Force -ErrorAction SilentlyContinue }` (`windows/run_once_after_528-install-glab.ps1.tmpl:28-35,52-95`).
  - Native exit codes are checked with `$LASTEXITCODE`. A failed package logs `Write-Warn` and the loop continues (`windows/run_onchange_before_202-install-scoop-packages.ps1.tmpl:50-54`).
- **Template-time errors:** chezmoi renders with `missingkey=error`.
  - For optional keys, test with `hasKey` (`{{ if hasKey . "env" }}`, `unix/run_once_after_590-install-ai-tools.sh.tmpl:25`) or read nested booleans with `index` (`index .features.idea.install "linux"`). `| default` does not help, because the missing-key error is raised on access.
  - Default optional lists: `{{- $gui_packages := .packages.linux.ubuntu.gui | default list -}}` (`linux/run_onchange_before_202-install-ubuntu-packages.sh.tmpl:22`).
  - Declare variables once with `:=` and reassign with `=` inside blocks. A `:=` inside `{{ if }}` creates a block-local variable (bug M2, see the comment at `unix/run_once_after_590-install-ai-tools.sh.tmpl:13`).

## Logging

**Framework:** shell functions from `home/.chezmoitemplates/common/script_helper`:

```bash
info()    { echo -e "\033[1;34m[INFO]\033[0m $*"; }
warn()    { echo -e "\033[1;33m[WARN]\033[0m $*"; }
error()   { echo -e "\033[1;31m[ERROR]❌ $*\033[0m"; }
success() { echo -e "\033[1;32m[SUCCESS]✅ $*\033[0m"; }
```

**Patterns:**
- **Start and finish banners:** open each script with `info ">>>>>> 🦥 Installing lazygit 🦥 <<<<<<"` and close it with `success ">>> 🦥 Installed lazygit: … 🦥"`. Tool emojis are the norm (🐑 Ollama, 🦊 glab, 🐢 atuin, 🤖 AI tools, 🌐 Caddy, 🛜 Tailscale).
- **Skip messages:** `info ">> <Tool>: feature flag disabled, skipping <<"` or `info ">> VPS detected: skipping <thing>"`.
- **Language:** write new log messages in English, like most of `unix/` and `vps/`. Older scripts log in pt-BR (`linux/run_once_before_102-configure-swapfile-zram.sh.tmpl`, `linux/run_once_before_204-init-zsh.sh.tmpl`, the idea installers).
- **Stderr:** `error` writes to stdout. Library functions redirect explicitly (`error "…" >&2`, as in `script_release_helpers`).
- **PowerShell:** `Write-Info` / `Write-Ok` / `Write-Warn` / `Write-Err` with fixed-width tags (`"[INFO]    $msg"`) and colors.
  - Keep user-facing strings in `.ps1.tmpl` ASCII. The pt-BR messages are written without diacritics (`versao`, `nao`, `ja`) in `windows/run_once_after_528-install-glab.ps1.tmpl` and `windows/run_once_after_530-install-idea-community.ps1.tmpl`. The only non-ASCII characters inside strings are the em dashes at `…530….ps1.tmpl:40,43`; non-ASCII elsewhere is in comments only (box-drawing banners).
- **Termux scripts** (`home/.chezmoiscripts/termux/`) don't include the helper and log with plain `echo`: `"==> 🤖 Termux: …"`, `"  → …"`, `✓` / `✗` / `⚠️`.
- **Standalone CLIs** (`home/dot_local/bin/executable_*`) are not templates, so they cannot include partials. They log with emoji-prefixed pt-BR `echo` (`✅`, `❌`, `⚠️`, `ℹ️`, `📦`, `🔐`, `🩺`).
- **Detection debug output** in `home/.chezmoi.yaml.tmpl:229-247` uses `writeToStdout` only when `stdinIsATTY`, so CI logs stay clean.
- **Never log secret values.** Tokens go only into request headers, never into stdout, stderr or URLs (`script_release_helpers:147-151`).

## Comments

**When to Comment:**
- **Explain why and record decisions where they apply:**
  - `home/.chezmoitemplates/linux/script_arch_based_only:1-16` says why pure Arch is excluded and which scripts depend on the guard.
  - `home/.chezmoitemplates/workplace/script_is_instivo:1-8` documents that the guard is intentionally always-exit.
  - Legacy scripts open with `# LEGADO (Instivo): …` (`linux/run_once_after_554-install-openvpn3.sh.tmpl:2`, `linux/run_once_after_655-configure-vpn-instivo.sh.tmpl:2`).
- **Cite bug IDs from `docs/pontos-de-atencao.md`** (A4, A5, M2, M4, B7, REL-04) next to the fix, e.g. `# ~/.ollama/models e ~/.ollama/id_ed25519* são mantidos (M4)` at `linux/run_once_after_504-install-ollama.sh.tmpl:28-29`.
  - Decision and threat IDs (`D-01`, `D-09`, `T-01-07`, `fase 1`) refer to `.planning/phases/…` files that are not in the working tree. Prefer a short inline rationale.
- **Template-only notes** go in Go comments so they never reach the output: `{{- /* … */ -}}`.
  - Close the comment in the same action (`*/}}` or `*/ -}}`). `home/private_dot_config/git/config.tmpl:43-47` opens `{{- /*` and "closes" with `/*- }}`, so the comment really ends at the next `*/}}` on line 47. Don't copy it.
- **Documenting a bash library:** wrap the doc in `{{/* … */}}` so it doesn't render (`home/.chezmoitemplates/common/script_release_helpers:2-24`). Use `#` comments for runtime notes.
- **PowerShell:** line 1 is the file name, line 2 the purpose.
- **Self-name headers** (`# chezmoi: <file>`) must match the real file. `vps/run_once_after_532-install-camofox.sh.tmpl:3` names `…530-install-camofox…`.
- **Language:** comments are in pt-BR or English (both are common). `README.md` and `docs/` are pt-BR.

**JSDoc/TSDoc:**
- Not applicable. For bash library functions, write a header comment with signature, behaviour and return contract:

```bash
# github_latest_tag OWNER/REPO
# Retorna a tag mais recente (ex: v0.66.3) do repositório GitHub.
# Retorna 1 e imprime erro em stderr se falhar.
github_latest_tag() {
  local repo="$1"
```

(`home/.chezmoitemplates/common/script_release_helpers:133-137`)

## Function Design

**Size:**
- One script does one job (`README.md`, "Convenções").
  - Bootstrap scripts run 15–183 lines; most are 20–80.
  - The largest are `linux/run_once_after_533-install-idea-community.sh.tmpl` (183), `linux/run_once_before_102-configure-swapfile-zram.sh.tmpl` (176) and `linux/run_onchange_before_202-install-ubuntu-packages.sh.tmpl` (170).
- Long operational logic belongs in a standalone CLI split into banner sections: `home/dot_local/bin/executable_omniroute-sync` (1671 lines; CONFIGURAÇÃO, UTILITÁRIOS, PERMISSÕES, VALIDAÇÃO, SQLITE, EXPORT, DOCTOR, RESTORE, STATUS, MAIN). Embedded Python goes in heredocs with `${VAR@Q}` quoting (`home/dot_local/bin/executable_hermes-sync:78-112`).
- Keep guard logic to 3–4 lines. A rationale comment may precede it.

**Parameters:**
- Bash functions copy positional arguments into `local` names on their first lines.
- CLIs dispatch subcommands with `case "${1:-}" in export) … ;; push) … ;; *) print_usage; exit 1 ;; esac` (`executable_hermes-sync:301-337`, `executable_omniroute-sync:1610-1671`).
- PowerShell helpers take `param($msg)`.

**Return Values:**
- Bash functions print the result with `printf '%s'` (no trailing newline) and return 0 or 1 (`github_latest_tag`). Callers capture it with `$(…)`.
- Predicates return the test status directly: `container_healthy() { [[ "$(container_health_status)" == "healthy" ]]; }` (`executable_omniroute-sync:250-252`).
- `run_doctor` accumulates a `failed` flag and ends with `return "$failed"`.

## Module Design

**Exports:**
- **Shared shell code** lives in `home/.chezmoitemplates/` and is inlined at render time with `{{ template "<scope>/<name>" . }}`. No helper library is installed on disk or `source`d at runtime.
- **Guards** are template-time conditions that render `exit 0`.
- **Package and tool lists** live in `home/.chezmoidata/` and are consumed with `range`, `index` and `hasKey`.
  - Data-driven installers dispatch on a per-record field: `unix/run_once_after_590-install-ai-tools.sh.tmpl:14-72` reads `feature_flag` and honours `block_on_workplace`.
  - To add a tool, add a record to `home/.chezmoidata/ai_tools.yaml`; do not touch the script.
- **Unused partials** (do not depend on them without checking): `windows/script_windows_only`, `common/script_is_not_headless`, `common/caddyfile_hermes` (the last references a non-existent `.features.ai.hermes.*`).

**Barrel Files:**
- **`home/dot_zshrc.tmpl`** sources every `~/.zshrc.d/*.zsh` in glob order. Add shell features as new numbered modules; never edit `.zshrc` for them.
- **`home/.chezmoi.yaml.tmpl`** is the only place that computes environment data (`settings`, `dirs`, `features`, `gpg`, `pager`). It emits them through `data:` with `{{ $data | toYaml | indent 2 }}` (`:283-284`).
- **`home/private_dot_config/git/config.tmpl`** includes exactly one per-context `config.*.inc` file.
- **`home/.chezmoiignore.tmpl`** routes by platform: it excludes whole `.chezmoiscripts/<platform>/**` trees and target paths per OS, Termux, VPS, hostname (Omarchy) and workplace (Itau).
  - The Omarchy block and the Itau block repeat about 45 lines and have drifted: `.config/dusnt/**` at `:102` vs `.config/dunst/**` at `:153`.

## Go Template Idioms

- **Env presence → bool:** `(env "CODESPACES" | not | not)` (`home/.chezmoi.yaml.tmpl:31`).
- **Avoid reassignment with nested `ternary`:** `$guiAvailable` is built as one expression (`home/.chezmoi.yaml.tmpl:110`).
- **Shell probes** run only on Linux, always end in `|| true`, and are skipped when `CHEZMOI_SKIP_SHELL_PROBES` is set (`home/.chezmoi.yaml.tmpl:73-97`). `output` and `lookPath` appear only in `home/.chezmoi.yaml.tmpl`.
- **sprig vocabulary in use:** `joinPath`, `include`, `decrypt`, `trim`, `lower`, `contains`, `hasPrefix`, `hasKey`, `index`, `ternary`, `default`, `concat`, `has`, `dict`, `printf`, `toJson`, `sha256sum`, `toYaml`, `indent`, `uniq`, `quote`, `replace`.
  - Set logic: `concat` + `has` (`linux/run_onchange_before_202-install-ubuntu-packages.sh.tmpl:21-26`).
  - Generated manifests: `range … | uniq` with `| quote` (`home/private_dot_config/homebrew/Brewfile.tmpl:1-3`).
- **`run_onchange_` scripts must contain what they depend on**, either by ranging the data in the body (`linux/run_onchange_before_201-install-arch-packages.sh.tmpl:18`) or with a hash comment (`windows/run_onchange_before_201-install-winget-packages.ps1.tmpl:4`). `darwin/run_onchange_after_502-install-darwin-packages-homebrew.sh.tmpl` has a static body, so editing the Brewfile/Caskfile data does not re-trigger it.
- **Wrap a whole config file in a context `if`** when it only makes sense in that context: `home/dot_zshrc.d/504-zup.zsh.tmpl:1` (`{{- if eq .settings.workplace "Zup" -}}`), `home/dot_zshrc.d/termux.zsh.tmpl:1`.
- **`.chezmoidata` is global.** `home/.chezmoidata/vps/features.yaml` loads on every machine. Restrict behaviour with a guard (`workplace/script_is_vps`) or in `home/.chezmoiignore.tmpl`. The `.chezmoidata/…` lines in `home/.chezmoiignore.tmpl:6,14,21,36,50,140` have no effect.
- **Whole-script gating with `.chezmoiignore.tmpl`** wins over in-script guards: an ignored script never runs. VPS-specific exclusions are listed one per line with a reason comment (`home/.chezmoiignore.tmpl:39-80`).

## Secrets

- **Encryption is GPG only.** `home/.chezmoi.yaml.tmpl:290-295` sets `encryption: gpg`, a `gpg.recipient` key ID and `args: [--quiet]`. Do not introduce `age`.
  - `age` appears only as an installed package (`home/.chezmoidata/termux/data.yaml:12`, `home/.chezmoiscripts/termux/run_once_before_099-termux-base-packages.sh.tmpl:20`, `home/.chezmoidata/linux/packages/archlinux.yaml`).
  - Two stale comments mention it: `home/dot_local/bin/executable_hermes-sync:6` and `home/dot_local/bin/executable_omniroute-sync:18,22`. Correct them when you edit those files.
- **Encrypted files** are named `encrypted_<attrs>_<name>.asc` (44 files). Add them with `chezmoi add --encrypt <target>`. Agents must never read, decrypt, edit or recreate `encrypted_*.asc` files.
- **Single-line keys** live in `home/dot_keys/encrypted_<name>-key.txt.asc` and are consumed by path:

```text
{{- $omniroute_key := joinPath .chezmoi.sourceDir "dot_keys" "encrypted_omniroute-key.txt.asc" -}}
{{- if eq .settings.workplace "Zup" }}
    {{- $omniroute_key = joinPath .chezmoi.sourceDir "dot_keys" "encrypted_omniroute-key-zup.txt.asc" -}}
{{- end }}
export OMNIROUTE_API_KEY={{ include $omniroute_key | decrypt | trim }}
```

  (`home/dot_zshrc.d/605-omniroute.zsh.tmpl:3-7`). The same templated pattern is used in:
  - `home/dot_claude/settings.json.tmpl` (`ANTHROPIC_AUTH_TOKEN`)
  - `home/dot_codex/auth.json.tmpl` (`OPENAI_API_KEY`)
  - `home/private_dot_config/opencode/opencode.json.tmpl` (`apiKey`)
  - `home/dot_zshrc.d/604-openclaude.zsh.tmpl` (`OPENAI_API_KEY`)
  - `home/dot_hindsight/coding-agent.json.tmpl` (`apiToken`)
  - `home/private_dot_wakatime.cfg.tmpl` (`api_key`)
  - `home/AppData/Roaming/devin/mcp_config.json.tmpl` (two `Authorization` headers, `oauthClientId`)
  - `home/dot_local/opt/stacks/synapse/data/homeserver.yaml.tmpl` (`password`, `registration_shared_secret`, `macaroon_secret_key`, `form_secret`)
  - `home/private_dot_config/glab-cli/private_config.yml.tmpl:78` uses the pipeline form `{{ joinPath … | include | decrypt }}` without `trim`. Prefer `| trim`.
- **Stack secrets:** each stack's `.env` is `encrypted_dot_env.asc` in the stack directory, consumed through `env_file: - .env` and `${VAR}` interpolation (`home/dot_local/opt/stacks/postgres/compose.yaml.tmpl:8-19`). Never inline values in compose.
- **Shell environment secrets** live in encrypted modules: `home/dot_zshrc.d/encrypted_300-ai-api-keys.zsh.asc`, `encrypted_403-instivo.zsh.asc`, `encrypted_404-zup-keys.zsh.asc`, `encrypted_405-github-keys.zsh.asc`. The plaintext `home/dot_zshrc.d/504-zup.zsh.tmpl` only maps `ZUP_*` variables to generic names (`export GITHUB_TOKEN=$ZUP_GITHUB_TOKEN`).
- **Hermes and OmniRoute state** is captured with `hermes-sync push` / `omniroute-sync push` (`chezmoi add --encrypt …`) and committed as `backup: update Hermes sync` / `backup: update OmniRoute sync`.
- **Never put a value in a commented example.** `home/dot_local/opt/stacks/camofox/compose.yaml.tmpl:22` holds a commented-out `PROXY_PASSWORD` entry with a plaintext literal; verify it is not a real credential. `home/AppData/Roaming/devin/mcp_config.json.tmpl:46-47` defines `IUCLICK_TOKEN` / `IUCLICK_COOKIES` as empty strings; fill them through `include … | decrypt`, never in plaintext.
- **Shared endpoints:** the OmniRoute base URL is a hardcoded public IP:port literal repeated in `home/dot_claude/settings.json.tmpl:7`, `home/private_dot_config/opencode/opencode.json.tmpl:19`, `home/dot_zshrc.d/604-openclaude.zsh.tmpl:116` and `home/dot_codex/private_config.toml.tmpl:13`. Don't add another copy; put shared endpoints in `.chezmoidata` (e.g. next to `home/.chezmoidata/omniroute.yaml`).

## Docker Compose

- **Images:** pin tags (`nousresearch/hermes-agent:v0.23.6`, `ghcr.io/open-webui/open-webui:v0.14.0`, `pgvector/pgvector:pg18`, `louislam/dockge:1`). `caddy:alpine` in `home/dot_local/opt/stacks/caddy/compose.yaml.tmpl:33` floats.
- **Service shape:** `container_name: <stack>`, `restart: unless-stopped`, named volumes declared as `<name>_data: null`.
  - Use `expose` for internal ports and route public traffic through Caddy.
  - Host `ports:` exist in `caddy`, `dockge`, `uptime-kuma` and `camofox` (`home/dot_local/opt/stacks/camofox/compose.yaml.tmpl:6` publishes API/noVNC/VNC directly; see A1 in `docs/pontos-de-atencao.md`). Don't add new ones.
  - Healthchecks: `postgres`, `redis`, `synapse`, `omniroute`, `camofox`.
  - `security_opt: - no-new-privileges:true` (`home/dot_local/opt/stacks/postgres/compose.yaml.tmpl:34-35`).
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
  - `feat(openwebui): update openwebui`
  - `chore(hermes): add config.yaml configs`
  - `fix(hermes): fix chezmoi mcp`
  - multi-scope separated by commas: `fix(hermes, synapse): change synapse flags`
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

---

*Convention analysis: 2026-12-10*
