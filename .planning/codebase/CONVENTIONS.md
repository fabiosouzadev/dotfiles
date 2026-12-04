---
last_mapped_commit: 03c540a4562c5dfb137d0506d41f080e78b910d4
last_mapped_at: 2026-12-04
---
# Coding Conventions

**Analysis Date:** 2026-12-04

Scope: everything tracked outside `.planning/`. The chezmoi source dir is `home/` (`.chezmoiroot` contains `home`); the CI harness lives in `ci/` and `.forgejo/workflows/validate.yml`; user docs live in `docs/` and `README.md`. There is no application code. The "code" is Go `text/template` files rendered by chezmoi (`*.tmpl`), Bash and PowerShell scripts, YAML/JSON/TOML data, Docker Compose files and one Caddyfile. The user-facing pt-BR version of this guide is `docs/convencoes-e-testes.md` (sections 1 to 5). It still names the Hermes Caddy partial `common/caddyfile_hermes.tmpl` (line 146); the real file is `home/.chezmoitemplates/common/caddyfile_hermes`.

## Naming Patterns

**Files:**
- chezmoi source attributes, combined in the order chezmoi requires:

| Prefix / suffix | Effect | Example |
|-----------------|--------|---------|
| `dot_` | becomes `.` in the target | `home/dot_zshrc.tmpl` → `~/.zshrc` |
| `private_` | no group/other permissions | `home/private_dot_config/`, `home/private_dot_ssh/` |
| `executable_` | executable bit | `home/dot_local/bin/executable_hermes-sync` |
| `readonly_` | no write bit | `home/private_dot_ssh/private_readonly_ssh-key-oracle-dev-2.key.pub` |
| `empty_` | keep the file even when empty | `home/private_dot_config/dunst/empty_dunstrc` |
| `literal_` | stop parsing attributes | `home/private_dot_config/i3/scripts/executable_literal_empty_workspace` → `empty_workspace` |
| `encrypted_` + `.asc` | GPG-encrypted (ASCII armor) | `home/dot_keys/encrypted_hindsight-key.txt.asc` |
| `.tmpl` | rendered as a Go template | `home/dot_m2/settings.xml.tmpl` |

- Scripts: `home/.chezmoiscripts/<platform>/run_<once|onchange>_<before|after>_<NNN>-<verb>-<target>.<sh|ps1>.tmpl`. The directory is the platform: `linux/`, `darwin/`, `unix/` (Linux and macOS), `termux/`, `vps/`, `windows/`. Verbs: `install`, `configure`, `compile`, `init`, `clone`.
  - Number ranges (README "Faixas de numeração"): `099–199` system base, `200–299` system packages and core tools, `500–599` runtimes and tools (VPS scripts use `505`, `530`–`532`), `600–699` post-configuration.
  - Use `run_onchange_` for data-driven scripts whose rendered body changes with the data (`linux/run_onchange_before_201-install-arch-packages.sh.tmpl`, `windows/run_onchange_before_202-install-scoop-packages.ps1.tmpl`); use `run_once_` for installers.
  - Always use `.sh.tmpl`. Three legacy names lack `.sh`: `linux/run_once_before_104-install-cirrus-driver-for-macbook.tmpl`, `linux/run_once_before_223-compile-nvim.tmpl`, `linux/run_once_before_224-compile-tmux.tmpl`.
  - chezmoi target names drop the `run_*_` prefix and `.tmpl`: `.chezmoiscripts/linux/run_once_before_216-install-wm.sh.tmpl` has the target `.chezmoiscripts/linux/216-install-wm.sh`. Write `.chezmoiignore.tmpl` entries against target names.
- Partials: `home/.chezmoitemplates/<group>/<name>`, no extension. Groups: `common/`, `linux/`, `darwin/`, `windows/`, `workplace/`. Guards are `script_<condition>` (`workplace/script_is_vps`, `workplace/script_is_not_vps`, `linux/script_linux_only`, `linux/script_arch_based_only`); helpers are `common/script_helper`, `common/script_release_helpers`, `common/script_eval_mise`, `common/script_validate_completions_path`. `common/caddyfile_hermes` is the only partial that uses `{{ define }}`; no template includes it, and it reads keys that do not exist (`.features.ai.hermes.*`).
- zsh modules: `home/dot_zshrc.d/NNN-name.zsh.tmpl`, loaded in lexical order (`1xx` shell base, `2xx` aliases/history, `3xx` integrations, `5xx` work, `6xx` AI tools, `999` completions last). Secret modules are `home/dot_zshrc.d/encrypted_NNN-name.zsh.asc`. `home/dot_zshrc.d/termux.zsh.tmpl` is the only module without a number.
- Data: `home/.chezmoidata/<topic>.<yaml|json>` at the root (`ai_tools.yaml`, `ollama.yaml`, `idea.yaml`, `omniroute.yaml`, `repos.json`) plus platform subdirectories (`linux/packages/archlinux.yaml`, `linux/packages/ubuntu.json`, `linux/linux.wm.json`, `darwin/packages.toml`, `windows/packages.yaml`, `termux/data.yaml`, `vps/features.yaml`).
- Stacks: `home/dot_local/opt/stacks/<stack>/compose.yaml.tmpl`, with `Caddyfile.tmpl`, `Dockerfile`, helper `.sh` files and `encrypted_dot_env.asc` beside it; Dockge is `home/dot_local/opt/dockge/compose.yaml.tmpl`. Keep the `.tmpl` suffix on every compose file, because `ci/compose-config.sh:48-52` only finds `compose.yaml.tmpl`.
- Secrets: one-line keys in `home/dot_keys/encrypted_<name>-key.txt.asc`; a stack `.env` as `encrypted_dot_env.asc` next to its compose file; other files as `encrypted_private_<file>.asc`.
- CI: `ci/<verb>-<noun>.sh` (`render.sh`, `compose-config.sh`, `check-regressions.sh`, `self-test.sh`, `test-release-helpers.sh`, `bootstrap-tools.sh`); fixtures `ci/profiles/<platform>[-<variant>].yaml`.
- Docs: kebab-case pt-BR names in `docs/` (`convencoes-e-testes.md`, `pontos-de-atencao.md`, `stack-e-integracoes.md`).

**Functions:**
- Shell functions are snake_case: `render_one`, `generate_base_config`, `download_and_verify` (`ci/`), `require_jq`, `github_latest_tag`, `gitlab_latest_tag` (`common/script_release_helpers`), `clone_or_update` (`unix/run_onchange_after_605-clone-my-repos.sh.tmpl`).
- Subcommands dispatch to `cmd_<sub>` plus a `usage()` that exits 2 (`cmd_gate`, `cmd_one`, `cmd_drift`, `cmd_base_config` in `ci/render.sh`).
- Test helpers: `c_<id>` per regression (`c_a4`, `c_m2_off` in `ci/check-regressions.sh`), `mut_<id>` / `probe_<id>` per mutation (`ci/self-test.sh`), `run_case` (`ci/test-release-helpers.sh`).
- Log helpers: `info`, `warn`, `error`, `success` (Bash, `common/script_helper`); `Write-Info`, `Write-Ok`, `Write-Warn`, `Write-Err` (PowerShell, defined in each `.ps1.tmpl`).

**Variables:**
- Shell globals and configuration: UPPER_SNAKE with env-overridable defaults: `SOURCE_ROOT="${SOURCE_ROOT:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"`, `CI_PROFILES_DIR`, `CI_TOOLS_DIR`, `CI_BASE_CONFIG` (`ci/render.sh:12-17`).
- Installer variables carry a tool prefix: `LG_TAG`, `LG_VERSION`, `LG_ARCH` (lazygit), `GLAB_OS`, `GLAB_ARCH`, `OLLAMA_VERSION`, `INSTALL_DIR`.
- Function locals are lowercase and declared with `local`: `local profile="$1"`, `local work`.
- Template variables: the config template uses `$camelCase` (`$isVps`, `$guiAvailable`, `$ollamaMode` in `home/.chezmoi.yaml.tmpl`); secret paths use `$<name>_key` (`$omniroute_key`, `$hindsight_key`) or `$<name>Key` (`$postgresKey` in `synapse/data/homeserver.yaml.tmpl`). Follow the file you edit.
- Data keys are snake_case (`feature_flag`, `block_on_workplace`, `completions_cmd`, `background_services`, `vps_host`). Computed settings mix camelCase (`guiAvailable`, `devContainer`, `inContainer`) and lowercase (`osid`, `ismanaged`, `linuxonmac`). Keys with hyphens need `index`: `index . "aur-packages"` (`linux/run_once_before_216-install-wm.sh.tmpl:37`).
- Feature flags are booleans named `features.<topic>.enabled` or `features.<topic>.install`.

**Types:**
- Not applicable (no typed language). Data shapes are implicit: document allowed values with YAML comments (`home/.chezmoidata/ollama.yaml` `version`, `home/.chezmoidata/idea.yaml`) and let the CI drift check enforce the keys computed by `home/.chezmoi.yaml.tmpl`.

## Code Style

**Formatting:**
- No formatter is configured (no shfmt, prettier, yamllint or `.editorconfig`). Match the file you edit.
- Indentation: 2 spaces in `ci/*.sh`, `common/script_release_helpers` and the Termux scripts; 4 spaces in the `unix/` and `vps/` installers (`unix/run_once_after_529-install-lazygit.sh.tmpl`) and in PowerShell; tabs in `home/private_dot_config/git/config.tmpl`.
- Shebang `#!/usr/bin/env bash` on every Bash script in `.chezmoiscripts/` and `ci/`. A whole-file flag can precede it if the action trims its newline, so the shebang still lands on line 1 of the output:

```bash
{{ if .features.ai.coding_assistants -}}
#!/usr/bin/env bash
```
  (`unix/run_once_after_524-install-cursor-cli.sh.tmpl`). Non-template scripts differ: `postgres/init-databases.sh` uses `#!/bin/bash`, `openknowledge/entrypoint.sh` uses `#!/bin/sh`.
- Add a vim modeline (first or last lines) naming the rendered file type: `# vim: filetype=bash` (scripts), `# vim: filetype=toml` (`.chezmoiexternals/*.toml.tmpl`), `# vim: filetype=yaml` (`home/.chezmoi.yaml.tmpl`), `# vim:ft=yaml` (`synapse/data/homeserver.yaml.tmpl`).
- Line endings: LF in the index (the local clone has `core.autocrlf=input`). `.gitattibutes` is misspelled, so git ignores it. Its `*.sh text eol=crlf` line would break Bash if it took effect, so do not rename the file to `.gitattributes` without removing that line. Two files are committed with CRLF: the two `user.js.tmpl` under `home/private_dot_mozilla/private_firefox/`. Windows working copies can hold CRLF, which is why `ci/render.sh` and `ci/test-release-helpers.sh` strip `\r` (`tr -d '\r'`) from template input and rendered output; keep doing that in new CI code.
- Log banners use emoji (`info ">>>>>> 🦥 Installing lazygit 🦥 <<<<<<"`), and `script_helper` adds ❌/✅ to `error`/`success`. PowerShell messages avoid accented characters ("glab ja instalado" in `windows/run_once_after_528-install-glab.ps1.tmpl`).
- Template whitespace: use `{{-` / `-}}` on logic-only lines so the output has no blank lines. For nested logic, put the indentation inside the delimiter so it is trimmed:

```text
{{-     if and (eq $wmName "i3") ( $features.i3.enabled ) }}
{{-         $enabled  = true }}
{{-     end }}
```
  (`linux/run_once_before_216-install-wm.sh.tmpl:22-24`). Long blocks can label their end with a shell comment: `{{ end -}} # if apt packages` (`linux/run_onchange_before_202-install-ubuntu-packages.sh.tmpl:30`).

**Linting:**
- `shellcheck` v0.11.0 (pinned in `ci/bootstrap-tools.sh`) runs from `ci/render.sh gate` with `--shell=bash --severity=warning --format=gcc` on rendered scripts (`ci/render.sh:434-457`). Scope: rendered targets under `.chezmoiscripts/` (except `.ps1`) and targets ending in `.sh` (`home/dot_screenlayout/executable_monitor.sh.tmpl`). Whitespace-only output is skipped.
- No suppressions: there is no `.shellcheckrc` and no `# shellcheck disable` anywhere (D-08). Fix the finding. When a template would render a constant shell test (SC2157), decide at template time instead, as `linux/run_onchange_before_202-install-ubuntu-packages.sh.tmpl:140-149` does with `{{- if .url }}`.
- Template validity: chezmoi renders with `missingkey=error`, and the CI gate renders every non-encrypted template for each simulated profile.
- Compose: `docker compose config -q` per stack (`ci/compose-config.sh`).
- Not linted: non-template shell files, zsh modules, PowerShell, Caddyfile, Dockerfiles (details in `TESTING.md`). There are no commit hooks or commitlint.

## Import Organization

There are no imports. The equivalent is the order of partial inclusions at the top of a script.

**Order (Bash scripts):**
1. Shebang, optional pt-BR header comment, optional `# vim: filetype=bash`
2. `set -euo pipefail` (optional: `common/script_helper` sets it)
3. Guards that only `exit 0`: `common/script_is_not_ephemeral`, `workplace/script_is_not_zup` / `workplace/script_is_zup`, a platform guard (`linux/script_linux_only`, `linux/script_arch_based_only`, `linux/script_ubuntu_only`, `darwin/script_darwin_only`)
4. `common/script_helper` (defines `info`/`warn`/`error`/`success`)
5. `common/script_release_helpers`, right after `script_helper`, only when the script discovers versions
6. Guards that log: `workplace/script_is_vps` / `workplace/script_is_not_vps` (they call `info`, so they come after `script_helper`)
7. Feature-flag gate: `info` line plus `exit 0`
8. Idempotency check (`command -v <tool>`), then the body

Reference skeleton, `home/.chezmoiscripts/vps/run_once_after_531-install-agentmemory.sh.tmpl`:

```bash
#!/usr/bin/env bash
# vim: filetype=bash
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
```

Variant: `linux/run_once_after_504-install-ollama.sh.tmpl:3-9` includes `script_helper` and `script_release_helpers` first (with `-}}`) and wraps the whole body in `{{- if .features.ollama.install }} … {{- end }}` instead of an `exit 0` gate. Termux scripts (`home/.chezmoiscripts/termux/*`) include no partials; `.chezmoiignore.tmpl:34-37` limits them to Termux.

**Path Aliases:**
- `{{ template "<group>/<name>" . }}` names a partial by its path under `home/.chezmoitemplates/`. Inside `range`, `.` is the loop item, so pass the root context: `{{ template "common/script_validate_completions_path" $ }}` (`unix/run_once_after_590-install-ai-tools.sh.tmpl:28`).

## Error Handling

**Shell scripts:**
- Strict mode comes from `common/script_helper` (`set -euo pipefail`, line 1).
- A guard that does not apply exits 0: a script that does not fit the machine succeeds, it never fails the apply.
- Fatal errors: `error "<what failed and what to do>"` then `exit 1`. Example: `error "zstd is required to extract the Ollama .tar.zst archive; install it with your package manager (apt install zstd / pacman -S zstd) and run chezmoi apply again"` (`linux/run_once_after_504-install-ollama.sh.tmpl:36`).
- Downloads always use `curl -f` and check the result:

```bash
if ! curl -fsSL "$LG_URL" -o "$TMPDIR/$LG_FILE"; then
    error "Failed to download $LG_URL"
    exit 1
fi
```
- Version discovery goes through the helpers: `LG_TAG=$(github_latest_tag jesseduffield/lazygit) || exit 1`, then `LG_VERSION="${LG_TAG#v}"` (`unix/run_once_after_529-install-lazygit.sh.tmpl:38-39`). Helpers validate the tag against `^v?[0-9]+(\.[0-9]+){1,3}([-+][0-9A-Za-z.-]+)?$` before it reaches a URL (`common/script_release_helpers:172-176`). Deviation: `github_latest_tag` returns 0 after a curl failure (`common/script_release_helpers:157-160`), so the caller continues with an empty tag and fails later at the download with a misleading message; `gitlab_latest_tag` returns 1 (line 200). New helpers must return non-zero on every failure path.
- Never print a token. `GITHUB_TOKEN` goes only into an `Authorization` header (`common/script_release_helpers:147-151`).
- Optional steps end in `|| true`: `sudo systemctl stop ollama 2>/dev/null || true`, `systemctl --user enable --now agentmemory.service || true`.
- Temporary directories: `mktemp -d` plus an EXIT trap. The lazygit, atuin and glab installers assign `TMPDIR=$(mktemp -d)`, which also overrides the `TMPDIR` environment variable for every later command; use another name (`WORK`, `work`) as `ci/` does. Under `set -u`, write traps as `trap 'rm -rf "${work:-}"' EXIT` (`ci/render.sh:74-76` explains why).
- Under `pipefail`, capture a command's output before testing it; `! cmd | grep -q .` misreads a non-zero `cmd` (`ci/render.sh:444-448`).
- `ci/` exit codes: 0 ok, 1 check failure, 2 usage error, D-09 violation or missing tool (`ci/render.sh:42`, `ci/compose-config.sh:31-33`).

**Templates:**
- A missing key fails the render (`map has no entry for key …`). Read optional keys with `hasKey` (`{{ if hasKey . "env" }}{{ .env }} {{ end }}`, `unix/run_once_after_590-install-ai-tools.sh.tmpl:25`) or `index`. `| default` only helps when the key exists with an empty value: `.packages.linux.ubuntu.gui | default list` works because `linux/packages/ubuntu-gui.json` defines `gui`.
- Inside `{{ if }}` / `{{ range }}`, reassign with `=`. `:=` declares a new variable scoped to the block and the outer value never changes (bug M2, comment at `unix/run_once_after_590-install-ai-tools.sh.tmpl:13`):

```text
{{- $featureEnabled := false -}}
{{- if eq .feature_flag "harness" }}{{ $featureEnabled = $.features.ai.harness }}{{- end -}}
```
- Close every `{{/*` with `*/}}`. `home/private_dot_config/git/config.tmpl:43-45` ends a comment with `/*- }}`; it only works because the next comment's `*/}}` (line 47) closes both.
- Keep shell-outs (`output`, `lookPath`, `stdinIsATTY`) in `home/.chezmoi.yaml.tmpl`, and have other templates read the computed `.settings.*`. That keeps CI renders hermetic.
- Gate by feature flag first, then by environment (README "Desenvolvimento").

**PowerShell:** `$ErrorActionPreference = 'Stop'` right after the template gates; idempotency with `Get-Command <x> -ErrorAction SilentlyContinue`; `exit 1` when a prerequisite is missing (`winget` in `windows/run_onchange_before_201-install-winget-packages.ps1.tmpl`).

## Logging

**Framework:** `info`, `warn`, `error`, `success` from `home/.chezmoitemplates/common/script_helper` (ANSI colors through `echo -e`). All four write to stdout; add `>&2` when a message must reach stderr, as `common/script_release_helpers` does.

**Patterns:**
- Open and close with a banner: `info ">>>>>> 🦊 Installing glab (GitLab CLI) 🦊 <<<<<<"` … `success ">>> 🦊 Installed glab: … 🦊"`.
- Log every skip before `exit 0`: `info ">> Dockage: feature flag disabled, skipping <<"` (`vps/run_once_after_505-install-dockge.sh.tmpl:8`).
- Write new log lines in English. Older scripts mix pt-BR (`success "Ollama rodando em background"` in `linux/504`, the `require_jq` messages).
- Termux scripts use plain `echo "  → …"` and `echo "✓ …"`.
- `home/.chezmoi.yaml.tmpl:228-247` prints its diagnostics with `writeToStdout` only when stdin is a TTY, so CI logs stay clean.
- CI output lines use fixed prefixes that other scripts grep for: `RENDER FAIL [<profile>] <path>: …`, `SHELLCHECK [<profile>] …`, `DRIFT [<profile>] missing <section>.<key>`, `PROFILE <p>: …`, `GATE OK` / `GATE FAILED`, `PASS <id>` / `FAIL <id>`, `CAUGHT` / `MISSED`, `COMPOSE OK` / `COMPOSE FAIL`, `TOOL <name> <version> <path>`. Keep them stable; `ci/self-test.sh` matches them literally.
- PowerShell: `Write-Host` wrappers printing `[INFO]` / `[OK]` / `[WARN]` / `[ERROR]` in color.

## Comments

**When to Comment:**
- Explain why, in pt-BR, citing the decision, bug or threat ID: `# Remove apenas binários e libs; preserva modelos e chave de identidade` with `(M4)` (`linux/run_once_after_504-install-ollama.sh.tmpl:28-29`), `(D-09)`, `(T-01-07)`, `(REL-04, D-10, D-11)`.
- Document every guard in a pt-BR `{{- /* … */ -}}` header above the logic: the rule, the reason and what depends on it. It renders nothing (`linux/script_arch_based_only`, `workplace/script_is_instivo`, the latter marked `LEGADO`).
- Open each `ci/` script with a pt-BR header covering purpose, inputs and invariants (`ci/self-test.sh:2-8`, `ci/render.sh:2-7`).
- Document allowed values next to the data: `version: "latest" # "latest" ou uma tag de release do GitHub …` (`home/.chezmoidata/ollama.yaml:3`).
- Put a partial's documentation inside a Go comment so it never reaches the rendered script (`common/script_release_helpers:2-24`). `ci/test-release-helpers.sh:94-97` deletes that block before sourcing the partial.
- To disable a line that contains a template action, use a template comment, not `#`; YAML `#` does not stop `{{ }}` from rendering (`{{/* - PUID={{ .chezmoi.uid }} … */}}` in `home/dot_local/opt/stacks/camofox/compose.yaml.tmpl:11-12`).
- Compose files use `# ====` section dividers and keep commented-out alternatives inline (the `chatgpt-web-codex-browser` block in `omniroute/compose.yaml.tmpl`, `health_uri` in `caddy/Caddyfile.tmpl`).

**JSDoc/TSDoc:**
- Not applicable. Shell helpers carry a usage comment right above the function: `# github_latest_tag OWNER/REPO` plus the return contract (`common/script_release_helpers:133-135`). CI scripts document their CLI and env vars in `usage()` (`ci/render.sh:26-45`).

## Function Design

**Size:** Small single-purpose functions in `ci/` (`render`, `run`, `render_or_fail` in `ci/check-regressions.sh`; one `c_<id>` per regression). Installers are linear scripts, one tool per script ("um script, uma responsabilidade", README).

**Parameters:** Positional arguments copied into named locals (`local profile="$1"; local file="$2"; local json="${3:-}"`); optional arguments read with `${N:-}`; optional configuration from env vars with defaults. Optional flags go in an array expanded safely under `set -u`:

```bash
local override_args=()
if [ -n "$override_json" ]; then
  override_args=(--override-data "$override_json")
fi
chezmoi … "${override_args[@]+"${override_args[@]}"}" execute-template …
```
(`ci/render.sh:106-120`)

**Return Values:** Exit status 0/1. Values go to stdout without a trailing newline (`printf '%s' "$tag"`). Results that a subshell would lose go to globals (`RENDER_OUT` in `ci/check-regressions.sh`) or through `printf -v "$__var"` (`ci/self-test.sh:53-60`). Check functions print a one-line reason before `return 1`: `|| { echo "sem qr-ssh() na saída renderizada"; return 1; }`.

## Module Design

**Exports:** Partials in `home/.chezmoitemplates/` are the shared modules, included by path. Shell-helper partials define functions inside the rendered script (`require_jq`, `github_latest_tag`, `gitlab_latest_tag`). Data in `home/.chezmoidata/` is the shared state.

**Barrel Files:** Not used. Each script includes exactly the partials it needs. `.chezmoidata` is global: every file, including `vps/features.yaml`, loads on every machine. Restrict behavior with guards or `.chezmoiignore.tmpl`, never by the data directory.

## Go Template Idioms

- Whole-file conditions for config files and modules: `{{- if eq .settings.workplace "Zup" -}}` (`home/dot_zshrc.d/504-zup.zsh.tmpl`), `{{- if .settings.termux -}}` (`home/dot_zshrc.d/termux.zsh.tmpl`). An empty render means chezmoi skips the script or does not create the file.
- Derive paths from data, never hardcode them: `.dirs.*`, `{{ .chezmoi.homeDir }}`, `joinPath .chezmoi.sourceDir …` for files inside the repo. Normalize Windows separators with `| replace "\\" "/"` (`home/.chezmoi.yaml.tmpl:155-167`). Existing hardcoded paths are debt, not a pattern: `/home/ubuntu/...` in `uptime-kuma/compose.yaml.tmpl` and `dockge/compose.yaml.tmpl`, `/home/<user>/...` hook paths in `home/dot_claude/settings.json.tmpl`.
- Feed booleans to the shell directly: `if {{ .features.runtime.background_services }}; then` renders `if true; then` (`linux/run_once_after_504-install-ollama.sh.tmpl:56`).
- Render data lists inline: `sudo pacman -Syyu --noconfirm --needed {{ range .packages.linux.arch.core }} {{.}}{{end}}` (`linux/run_onchange_before_201-install-arch-packages.sh.tmpl`). When the body does not show the data (PowerShell), add a hash comment so `run_onchange_` re-runs: `# Hash: {{ .packages.windows.scoop | toJson | sha256sum }}`.
- Coerce env vars to booleans with `env "X" | not | not`, and build nested settings with `dict` and `ternary` (`home/.chezmoi.yaml.tmpl:17-28`, `:110`).
- OS-family tests repeat inline: `(or (.settings.osid | lower | contains "endeavouros") (.settings.osid | lower | contains "cachyos"))`. Keep them in sync with `linux/script_arch_based_only`, whose header lists the dependents.

## Data Layout (`home/.chezmoidata/`)

- One file per topic. Top-level namespaces: `ai_tools`, `packages`, `fonts`, `linux` (kernels), `omniroute`, `repos`, `termux`, plus flags under `features.<topic>`.
- `.features` merges two sources: the `features` dict in `home/.chezmoi.yaml.tmpl:180-195` (`sudo`, `systemd`, `runtime`, `kernels`, `rtl8821ce`, `i3`, `niri`, `ollama.install`, `ollama.mode`) and the data files (`features.ai.*` in `ai_tools.yaml`, `features.ollama.*` in `ollama.yaml`, `features.idea.*`, `features.repos.*`, `features.{dockge,tailscale,hermes.*}` in `vps/features.yaml`).
- Tool lists are records with uniform fields. `ai_tools.yaml` uses `name`, `package` or `url`, `feature_flag`, and optional `env`, `shell`, `completions_cmd`, `block_on_workplace`; consumers test the optional fields with `hasKey`.
- Version knobs live in data: `features.ollama.version` (`"latest"` or a release tag), `features.idea.version`, `omniroute.install.version`.
- Pick the neighbor's format: YAML at the root, JSON for `linux/packages/ubuntu*.json`, `linux/linux.wm.json` and `repos.json`, TOML for `darwin/packages.toml`.
- Maps merge recursively, but a list defined in two files is replaced, not concatenated, and files load in lexical order. `linux/packages/ubuntu-gui.json` (name strings) loads before `linux/packages/ubuntu.json` (objects), so `ubuntu.json` wins `ppas`, `sources` and `debs`. Do not define the same list in two files.
- A new key computed in `home/.chezmoi.yaml.tmpl` must also go into all five `ci/profiles/*.yaml`; `bash ci/render.sh drift` reports the gap.
- VPS domain and IP belong in variables under `home/.chezmoidata/vps/` (HYG-01, Phase 2). They are still hardcoded in `caddy/Caddyfile.tmpl`, `synapse/data/homeserver.yaml.tmpl`, the AI-client templates and `termux/data.yaml` (`termux.ssh.vps_host`); do not add more copies.

## Docker Compose and Caddyfile

**Compose (`home/dot_local/opt/stacks/<stack>/compose.yaml.tmpl`):**
- `container_name` matching the stack name and `restart: unless-stopped` on every service.
- Pin image tags: `redis:8.6.5-alpine`, `nousresearch/hermes-agent:v0.23.6`, `ghcr.io/vectorize-io/hindsight:1.2.3`. Floating tags still present (REL-02, Phase 4): `ollama/ollama:latest`, `caddy:alpine`, `louislam/dockge:1`, `louislam/uptime-kuma:2`, `pgvector/pgvector:pg18`, `openknowledge:latest` (local build).
- Use `expose` for internal ports; only Caddy should publish `ports` (NET-02). Dockge (5001), Camofox (9377, 6080, 5901) and Uptime Kuma (3001, which clashes with Caddy) also publish today.
- Networks: the owning stack declares `name: <x>-network` (`redis` and `postgres` add `driver: bridge`), and consumers declare it `external: true`. `edge-network` is external in every stack (created outside Compose) and links Caddy to the public services.
- Secrets: `env_file: .env` relative to the stack directory (the `.env` comes from `encrypted_dot_env.asc` next to it) and `${VAR}` interpolation. Never inline values. Do not use absolute `env_file` paths: `hermes/compose.yaml.tmpl:12-13` points at `{{ .chezmoi.homeDir }}/.hermes/.env`, which `ci/compose-config.sh` cannot stub (see `TESTING.md`, CI status).
- Host paths come from `{{ .chezmoi.homeDir }}` and ownership from `PUID={{ .chezmoi.uid }}` / `PGID={{ .chezmoi.gid }}`.
- Add healthchecks and `deploy.resources.limits`; `security_opt: [no-new-privileges:true]` as in `postgres/compose.yaml.tmpl`.

**Caddyfile (`home/dot_local/opt/stacks/caddy/Caddyfile.tmpl`, no template actions):**
- A `(common)` snippet (compression, security headers, `-Server`, JSON log to stdout) imported first in every site:

```text
hindsight.<domain>, http://:9999 {
    import common

    handle /v1/* {
        reverse_proxy hindsight:8888
    }

    handle {
        reverse_proxy hindsight:9999
    }
}
```
- Site address lists hold the public hostnames plus an `http://:<port>` listener; Phase 2 (D-01) removes the `http://` listeners.
- Upstreams are container names and internal ports on `edge-network` (`reverse_proxy omniroute:20129`); route by path with `handle /prefix/*` plus a catch-all `handle` (Hindsight block, lines 58-72); tune long requests per site with `transport http { read_timeout 300s }` (hermes-api, lines 42-50).
- Each Caddy listener port is published in `caddy/compose.yaml.tmpl` `ports:` with a trailing `#<service>` comment; change both files together.

## Secrets

- GPG only (`encryption: gpg`, `home/.chezmoi.yaml.tmpl:290`); do not use `age`, even though `hermes-sync` / `omniroute-sync` comments mention it (HYG-07).
- Agents never read, decrypt, edit, rename or recreate `encrypted_*.asc` files (`AGENTS.md`, D-09). A change that needs a new or edited secret becomes a manual step for the user (`chezmoi add --encrypt <file>`).
- Consume secrets in one of the two shapes the CI stub recognizes (`ci/render.sh:96`):

```text
{{- $hindsight_key := joinPath .chezmoi.sourceDir "dot_keys" "encrypted_hindsight-key.txt.asc" -}}
  "apiToken": "{{ include $hindsight_key | decrypt | trim }}",
```
  (`home/dot_hindsight/coding-agent.json.tmpl:1,5`), or inline `{{ joinPath .chezmoi.sourceDir "private_dot_config" "glab-cli" "encrypted_zup_token.txt.asc" | include | decrypt }}` (`home/private_dot_config/glab-cli/private_config.yml.tmpl:78`).
- Do not write the word `decrypt` anywhere else in a `.tmpl`, comments included: after stubbing, `ci/render.sh:98-103` exits 2 if the word survives.
- For a context-dependent key, reassign the path before use (`home/dot_claude/settings.json.tmpl:1-4`, `home/dot_zshrc.d/605-omniroute.zsh.tmpl`).
- Secret environment variables live in `home/dot_zshrc.d/encrypted_NNN-*.zsh.asc`; plaintext modules only map them (`home/dot_zshrc.d/504-zup.zsh.tmpl`).

## Language

- User-facing docs in pt-BR (`docs/`, `README.md`, `AGENTS.md`); `.planning/codebase/*` in English.
- Comments in pt-BR in guards, data and most of `ci/` (`ci/test-release-helpers.sh` is in English); mixed elsewhere. CI pattern (01-01): pt-BR comments, English log lines.
- Commit messages in English.

## Commit Conventions

- Conventional Commits, `type(scope): subject`, English, lowercase imperative, committed straight to `main` (remote on Codeberg, no PRs). Every push runs `.forgejo/workflows/validate.yml`.
- History (1,438 commits, 1,270 in the format): `chore` 601, `fix` 338, `feat` 259, `docs` 52, `refactor` 17, `test` 4, `perf` 1.
- Scopes: a stack or tool (`hermes`, `omniroute`, `hindsight`, `synapse`, `caddy`, `camofox`), several comma-separated (`fix(hermes, synapse): …`), or a GSD id (`test(01-05): …`, `docs(01-04): …`, `docs(phase-01): …`, `docs(state): …`).
- Give substantive commits a wrapped body explaining why and what was verified (`452e8c2`, `c5d514f`, `12bdda1`). Agent-made commits end with a `Co-Authored-By:` trailer.
- Non-conforming automated messages: `backup: update OmniRoute sync` / `backup: update Hermes sync`, suggested by `home/dot_local/bin/executable_omniroute-sync:1645` and `executable_hermes-sync:309`.
- Avoid trial-and-error pushes with identical subjects (six `fix(hermes, synapse): change synapse flags` commits on 2026-12-02/03; `8ff6f5b` among them turned CI red). Run `bash ci/render.sh gate` and `bash ci/compose-config.sh` locally before pushing.

---

*Convention analysis: 2026-12-04*
