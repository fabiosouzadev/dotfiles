---
last_mapped_commit: ab483ce027207e84d14b08cbf8c1d2e505e6e81c
last_mapped_at: 2026-12-10
---
# Codebase Concerns

**Analysis Date:** 2026-12-10

Scope: the chezmoi source state in `home/` (`.chezmoiroot` contains `home`), plus the root `README.md` and `docs/`. Severity tags: **[High]**, **[Medium]**, **[Low]**. Secrets are named only by file path and key name. No secret value, prefix or fragment appears in this document.

## Tech Debt

**[High] The CI gate, planning files and `AGENTS.md` were deleted, but the docs still describe them:**
- Issue: Commit `ab483ce` ("chore: add personal memories", 2026-12-09) deleted `.forgejo/workflows/validate.yml`, all of `ci/`, `.planning/` and `AGENTS.md`. The commit message does not mention any deletion. The same commit also edits `home/AppData/Roaming/devin/mcp_config.json.tmpl`.
  - The deleted `ci/` files are `render.sh`, `check-regressions.sh` (13 render regression checks), `self-test.sh`, `compose-config.sh`, `test-release-helpers.sh`, `bootstrap-tools.sh` and `profiles/{linux-arch,linux-user,vps,macos,termux}.yaml`.
  - The tree now has no `ci/`, `.forgejo/` or `.github/`. `.gitignore` only ignores `.claude/`.
- Files: `README.md` (lines 218, 221), `docs/convencoes-e-testes.md` (lines 166-209, 251-265), `docs/estrutura.md` (lines 16-19), `docs/arquitetura.md` (lines 16-17)
- Impact: Nothing validates a push. The documented commands (`bash ci/render.sh gate`, `bash ci/check-regressions.sh`) fail. Bugs fixed in phase 1 (A4, A5, M2, M4, B7) can come back unnoticed. One regression is already in the tree: `github_latest_tag` (see Known Bugs).
- Fix approach: Restore the files with `git checkout ab483ce^ -- ci .forgejo AGENTS.md` (add `.planning` only if wanted), re-enable Forgejo Actions, and confirm a green run. If the removal was intentional, remove the CI sections from `README.md` and `docs/` in the same commit.

**[Medium] `docs/` and `README.md` no longer match the files:**
- Issue:
  - Image versions in `docs/stack-e-integracoes.md` (lines 122, 147, 164, 167, 169, 173) are out of date:

    | Image | Docs say | Compose pins |
    |---|---|---|
    | Hermes | `v0.23.3` | `v0.23.6` (`home/dot_local/opt/stacks/hermes/compose.yaml.tmpl:3`) |
    | OmniRoute | `3.8.54-web-bun` | `3.8.55-web-bun` (`home/dot_local/opt/stacks/omniroute/compose.yaml.tmpl:3`) |
    | Open WebUI | `v0.13.0` | `v0.14.0` (`home/dot_local/opt/stacks/openwebui/compose.yaml.tmpl:3`) |
    | Synapse | `sha-5e78aad` | `sha-78f7dba` (`home/dot_local/opt/stacks/synapse/compose.yaml.tmpl:3`) |

  - `docs/stack-e-integracoes.md:148` says the Hermes dashboard has `basic_auth` in `config.yaml`. `home/dot_hermes/config.yaml.tmpl` has no `basic_auth`; its `dashboard:` block (line 2582) only sets `theme`. Commit `3bb3b57` removed it.
  - `docs/stack-e-integracoes.md:146` lists 4 Hermes MCP servers. `home/dot_hermes/config.yaml.tmpl:1735-1760` defines 5: `notion`, `composio`, `personal`, `my-dotfiles` and `openknowledge`. Two of these are Hindsight banks.
  - `docs/stack-e-integracoes.md:180` and B1 in `docs/pontos-de-atencao.md` describe hostnames as `<service>-fabiosouzadev.duckdns.org`. `home/dot_local/opt/stacks/caddy/Caddyfile.tmpl` uses `<service>.fabiosouzadev.mywire.org` as the primary name, with aliases on four other dynamic-DNS domains. `uptime.` replaces `monitoring-`.
  - `docs/arquitetura.md:304` and `docs/pontos-de-atencao.md:181` count 41 `encrypted_*.asc` files. There are 44.
  - `docs/arquitetura.md:103` says `ollama.install` is on outside the VPS. `home/.chezmoi.yaml.tmpl:191` hard-codes `false`, and the old expression sits commented out at lines 197-202.
  - `docs/estrutura.md:89` counts 11 `unix/` scripts. There are 10 (the total of 50 in `docs/arquitetura.md:207` is correct).
  - `docs/estrutura.md:113`, `docs/arquitetura.md:358` and `docs/convencoes-e-testes.md:146` name `common/caddyfile_hermes.tmpl`. The file is `home/.chezmoitemplates/common/caddyfile_hermes`.
  - `docs/estrutura.md:171` says `dot_keys/` holds the Hindsight, OmniRoute and WakaTime keys. It also holds `encrypted_omniroute-key-zup.txt.asc` and `encrypted_bulk-metadata-edit-key.txt.asc`.
  - None of these are documented anywhere:
    - `home/AppData/Roaming/devin/mcp_config.json.tmpl` (Devin MCP servers).
    - The removal of `AppData/**` from the Itaú ignore block (commit `ce9a25a`).
    - `home/dot_hermes/home/` (himalaya config, encrypted CV PDF).
    - `home/dot_hermes/encrypted_private_matrix-recovery-key.txt.asc`.
    - The Hindsight `/v1/*` and `/mcp/*` routes (`Caddyfile.tmpl:59-73`).
    - Open WebUI on `omniroute-network` (`home/dot_local/opt/stacks/openwebui/compose.yaml.tmpl:12`).
    - Hermes joining `hindsight-network`, `camofox-network` and `openknowledge-network` (`home/dot_local/opt/stacks/hermes/compose.yaml.tmpl:23-27`).
  - The `README.md:20-35` Quick Start runs `chezmoi init --apply fabiosouzadev`. chezmoi resolves that to `github.com/fabiosouzadev/dotfiles`, i.e. the GitHub mirror, not the Codeberg `origin`.
  - Stated rules the files break:
    - `README.md:226`: paths come from `.chezmoi.homeDir` and are never absolute.
    - `README.md:204`: `.env`, caches and logs stay out of the repo.
    - `docs/convencoes-e-testes.md:160`: no plaintext token in a `.tmpl`.
    - Evidence: see "Machine-specific absolute paths" below and Security Considerations.
- Files: `README.md`, `docs/arquitetura.md`, `docs/estrutura.md`, `docs/stack-e-integracoes.md`, `docs/convencoes-e-testes.md`, `docs/pontos-de-atencao.md`
- Impact: Planners and agents act on wrong facts. The `basic_auth` claim gives false confidence about dashboard exposure.
- Fix approach: Change the docs in the same commit as the config. Generate the image table from the `image:` lines in `home/dot_local/opt/stacks/*/compose.yaml.tmpl` instead of copying it by hand. In the README, use `chezmoi init --apply https://codeberg.org/fabiosouzadev/dotfiles.git`, or state that the GitHub mirror is the bootstrap source.

**[Medium] The earlier concerns list `docs/pontos-de-atencao.md` (revised 2026-11-24) is stale. Current status of each item:**
- Issue: The list cites `.planning/codebase/CONCERNS.md` as its source (line 5), and that file no longer exists. Each item, checked against the current files:

| Item | Status | Evidence |
|---|---|---|
| A1 HTTP ports on all interfaces | Open | `home/dot_local/opt/stacks/caddy/compose.yaml.tmpl:37-51` (11 ports beyond 80/443); `http://:<port>` site blocks at `Caddyfile.tmpl:17,22,27,33,38,43,54,59,75,80,89`; `camofox/compose.yaml.tmpl:6,13,36-37`; `home/dot_local/opt/dockge/compose.yaml.tmpl:6-8` |
| A2 OmniRoute key over plain HTTP | Open | `http://<VPS public IP>:20129/v1` in `home/dot_claude/settings.json.tmpl:7`, `home/dot_codex/private_config.toml.tmpl:13`, `home/private_dot_config/opencode/opencode.json.tmpl:19`, `home/dot_zshrc.d/604-openclaude.zsh.tmpl:116`. The HTTPS route `omniroute-api.*` already exists (`Caddyfile.tmpl:80`) |
| A3 `docker.sock` in network services | Open | `home/dot_local/opt/dockge/compose.yaml.tmpl:10,28`; `home/dot_local/opt/stacks/uptime-kuma/compose.yaml.tmpl:8` |
| A4 Ollama root-mode key | Fixed | `home/.chezmoiscripts/linux/run_once_after_504-install-ollama.sh.tmpl:101` uses `.features.ollama.environments` |
| A5 Termux missing key | Fixed | `home/dot_zshrc.d/termux.zsh.tmpl:124` uses `.termux.ssh.vps_host` |
| A6 No backups of stack data | Open | nothing under `home/` references `pg_dump`, `restic`, `borg`, `rclone` or timers |
| M1 `ALLOW_API_KEY_REVEAL=true` | Open | `home/dot_local/opt/stacks/omniroute/compose.yaml.tmpl:36` |
| M2 Composio `:=` shadowing | Fixed | `home/.chezmoiscripts/unix/run_once_after_590-install-ai-tools.sh.tmpl:16-19,41` use `=` |
| M3 Port 3001 conflict + `/home/ubuntu` path | Open | `caddy/compose.yaml.tmpl:41` and `uptime-kuma/compose.yaml.tmpl:7,9-10` |
| M4 `rm -rf ~/.ollama` | Fixed | `run_once_after_504-install-ollama.sh.tmpl:28-31` removes only `bin`/`lib` |
| M5 Unpinned dependencies | Open, wider | Still: `caddy/compose.yaml.tmpl:33`, `ollama/compose.yaml.tmpl:3`, `home/private_dot_config/mise/config.toml.tmpl:3-15`, `openknowledge/Dockerfile:11`. New: see Dependencies at Risk |
| M6 Divergent OmniRoute versions | Open | compose `3.8.55-web-bun`; orphan `home/dot_local/opt/stacks/omniroute/Dockerfile:1` on `3.8.49-web` from the old publisher; unused `home/.chezmoidata/omniroute.yaml:7` (`3.8.46`); commented service at `omniroute/compose.yaml.tmpl:94-107` references `v3.8.51` |
| M7 Fragile release discovery | Fixed, then regressed | `home/.chezmoitemplates/common/script_release_helpers` adds jq, a SHA-pinned jq fallback and tag validation, but line 159 now returns `0` on curl failure (see Known Bugs) |
| M8 No CI | Reopened | CI added in phase 1, deleted in `ab483ce` |
| M9 Hindsight client on unpublished port | Fixed, with a gap | `home/dot_hindsight/coding-agent.json.tmpl:4` uses HTTPS and `Caddyfile.tmpl:62-68` routes `/v1/*` and `/mcp/*`. The same routes are still served over plain HTTP on `http://:9999` (`Caddyfile.tmpl:59`) |
| M10 Single GPG key | Open, worse | 44 `.asc` files, one recipient (`home/.chezmoi.yaml.tmpl:290-295`). The key is also used on the Itaú workstation (see Security Considerations) |
| B1 Hard-coded domain/IP | Open, worse | 5 dynamic-DNS domain families in `Caddyfile.tmpl`; the VPS IP in 5 files (the 4 A2 files plus `omniroute/compose.yaml.tmpl:27`) |
| B2 ARENA ELO sync off | Open | `omniroute/compose.yaml.tmpl:61` |
| B3 Disabled `chatgpt-web-codex-browser` | Open | `omniroute/compose.yaml.tmpl:94-107,118-119` |
| B4 Debug logging | Open, wider | `omniroute/compose.yaml.tmpl:15`, `hindsight/compose.yaml.tmpl:19`, `qdrant/compose.yaml.tmpl:18`, `home/dot_hindsight/coding-agent.json.tmpl:43` |
| B5 8 GB heap without limit | Changed | heap is now 512 MB (`omniroute/compose.yaml.tmpl:63-64`). The container still has no memory limit, and 512 MB may OOM under load |
| B6 `HISTSIZE=1000000000` | Open | `home/dot_zshrc.d/102-history.zsh.tmpl:1-2` |
| B7 macOS Ollama key | Fixed | `home/.chezmoiscripts/darwin/run_once_after_504-install-ollama-darwin.sh.tmpl:12-15` |
| B8 Comments say "age" | Open | `home/dot_local/bin/executable_hermes-sync:6`; `home/dot_local/bin/executable_omniroute-sync:18,22,428,897,994`; `home/dot_claude/settings.json.tmpl:255` |
| B9 Duplicates and leftovers | Open, worse | 3 byte-identical Synapse log configs and 3 signing keys, of which only the `mywire` ones are used (`synapse/data/homeserver.yaml.tmpl:49,64`); `home/private_dot_config/hypr/hyprland.conf.save` |
| B10 Partial monitoring | Open | `hindsight/compose.yaml.tmpl:191-198` healthcheck commented out; Uptime Kuma monitors live only in its volume |

  - Other open items listed in `docs/arquitetura.md` (lines 353-365) and `docs/stack-e-integracoes.md` (lines 191-196):
    - The legacy `workplace/script_is_instivo` guard.
    - The unused `caddyfile_hermes`, which reads the nonexistent `.features.ai.hermes.*`.
    - The `.config/dusnt/**` typo at `home/.chezmoiignore.tmpl:102`.
    - `agentmemory.service` and `camofox.service` are enabled by scripts but not shipped in the repo.
- Files: `docs/pontos-de-atencao.md`
- Impact: The register says items are confirmed or fixed when they are not. New risks (Security Considerations below) are missing from it.
- Fix approach: Replace the register with this file or keep one source of truth. Track each item with a status and the verifying commit.

**[Medium] Orphaned, legacy and dead files in the source state:**
- Issue: These files no longer serve a live purpose:
  - `home/dot_local/opt/stacks/omniroute/Dockerfile`: no compose `build:` uses it.
  - `home/.chezmoidata/omniroute.yaml`: no template reads `.omniroute.*`.
  - `home/.chezmoitemplates/common/caddyfile_hermes`: never included.
  - `home/private_dot_config/private_systemd/private_user/omniroute.service.tmpl`: runs OmniRoute from `~/.local/src/OmniRoute` with `~/.omniroute/.env`, neither of which is managed. OmniRoute runs in Docker.
  - `home/dot_claude-code-router/config.json`: no installer references claude-code-router.
  - `home/private_dot_coderabbit/encrypted_private_auth.json.asc`: the installer was removed in `851a173`.
  - Instivo leftovers:
    - `home/dot_zshrc.d/encrypted_403-instivo.zsh.asc`, a former employer's secrets module that every zsh session still sources.
    - `home/.chezmoiscripts/linux/run_once_after_554-install-openvpn3.sh.tmpl` and `home/.chezmoiscripts/linux/run_once_after_655-configure-vpn-instivo.sh.tmpl`.
    - The guard `home/.chezmoitemplates/workplace/script_is_instivo`.
  - Empty externals: `home/.chezmoiexternals/firefox.toml.tmpl`, `home/.chezmoiexternals/icons.toml.tmpl`.
  - Synapse files for retired server names:
    - `home/dot_local/opt/stacks/synapse/data/matrix-fabiosouzadev.duckdns.org.log.config.tmpl`
    - `home/dot_local/opt/stacks/synapse/data/matrixfabiosouzadev.duckdns.org.log.config.tmpl`
    - `home/dot_local/opt/stacks/synapse/data/encrypted_matrix-fabiosouzadev.duckdns.org.signing.key.asc`
    - `home/dot_local/opt/stacks/synapse/data/encrypted_matrixfabiosouzadev.duckdns.org.signing.key.asc`
  - An editor backup: `home/private_dot_config/hypr/hyprland.conf.save`, identical to `hyprland.conf` apart from one blank line.
  - An unused `postgres_data` volume in `home/dot_local/opt/stacks/synapse/compose.yaml.tmpl:31-32`.
  - Stale aliases:
    - `home/dot_zshrc.d/606-hermes.zsh.tmpl:7-11` targets a `hermes-gateway.service` that does not exist.
    - `home/dot_zshrc.d/termux.zsh.tmpl:33` runs `journalctl -u omniroute`, but OmniRoute runs in Docker.
  - A copy-pasted header in `home/dot_local/opt/stacks/caddy/compose.yaml.tmpl:2` says "OmniRoute". Line 8 creates a network named `edge`, but the stacks use `edge-network`.
- Files: listed above
- Impact: Clutter hides the real configuration. Orphan secrets (CodeRabbit, Instivo, old signing keys) are still decrypted on every machine except the Itaú and omarchy hosts, which ignore their paths. Stale aliases fail at use time.
- Fix approach: Delete the files with `chezmoi forget` or `git rm`. Revoke or rotate the Instivo and CodeRabbit credentials before deleting them.

**[Medium] Runtime and generated state is committed as source:**
- Issue: Several apps rewrite files that chezmoi also manages:
  - `home/dot_codex/private_config.toml.tmpl:26-59`: Codex `[hooks.state] trusted_hash` entries and `[projects]` trust.
  - `home/dot_qwen/settings.json.tmpl:14-200` and `home/dot_claude/settings.json.tmpl:30-221`: hook and `statusLine` blocks generated by the GSD and Hindsight installers. The Claude file also has a duplicate top-level `"permissions"` key (lines 15 and 222), a sign of merged generated output.
  - `home/dot_claude/settings.json.tmpl:238-265`: generated `autoMode.environment` prose. It names the GitHub remote and "age-encrypted" secrets, both wrong.
  - `home/dot_hermes/config.yaml.tmpl:2587-2589`: Hermes onboarding state.
  - Firefox `home/private_dot_mozilla/private_firefox/installs.ini.tmpl` and `profiles.ini.tmpl`: install-hash sections.
  - `home/private_dot_ssh/private_known_hosts.tmpl`: SSH appends to it.
  - Data dumps also live in the repo:
    - `home/dot_local/opt/stacks/omniroute/restore/encrypted_private_config.sql.asc` (about 0.5 MB, changed in 12 commits).
    - `.../restore/sync/encrypted_private_manifest.json.asc` and `.../restore/sync/encrypted_private_backup-note.txt.asc`.
    - A personal document, `home/dot_hermes/home/documents/encrypted_curriculo_atualizado_ats.pdf.asc` (about 0.5 MB).
- Files: listed above
- Impact: These files are permanently dirty in `chezmoi diff`. `chezmoi apply` overwrites settings the apps wrote, or the apps overwrite the repo. Every backup grows the repo.
- Fix approach: Keep only stable keys in templates. Merge app-written keys with `modify_` scripts or `create_` files, or move them to `.chezmoiignore`. Store DB dumps and documents outside Git (object storage via restic or rclone), and keep only restore instructions in the repo.

**[Medium] Machine-specific absolute paths in templates:**
- Issue: Templates hard-code a single machine's paths instead of using `{{ .chezmoi.homeDir }}`:
  - `/home/fabio.souza`: `home/dot_qwen/settings.json.tmpl` (18 lines, 20-194), `home/dot_claude/settings.json.tmpl` (19 lines, 36-220), `home/dot_codex/private_config.toml.tmpl` (12 lines, 23-58), `home/private_dot_config/opencode/opencode.json.tmpl:11`.
  - `/Users/fabiosouzadev` (macOS): `home/dot_claude/settings.json.tmpl:250,262,264`.
  - `/home/fabiosouzadev`: `home/private_dot_config/greenclip.toml:2`, `home/private_dot_config/networkmanager_dmenu/empty_config.ini:2`.
  - `C:\Users\FVSSTAO`: `home/AppData/Roaming/devin/mcp_config.json.tmpl:9`.
  - `/home/ubuntu`: `home/dot_local/opt/dockge/compose.yaml.tmpl:24`, `home/dot_local/opt/stacks/uptime-kuma/compose.yaml.tmpl:7`.
  - Hard-coded architectures: `amd64` in `home/.chezmoiscripts/linux/run_once_after_504-install-ollama.sh.tmpl:45`; `x86_64` nightly downloads in `home/.chezmoiscripts/linux/run_once_before_223-compile-nvim.tmpl:18-25`.
- Files: listed above
- Impact: Hooks, MCP servers and mounts break on every machine except the one that generated them. `home/dot_claude/settings.json.tmpl` mixes paths from two machines, so it cannot work fully anywhere.
- Fix approach: Template every path from `.chezmoi.homeDir`. Pick the architecture from `.chezmoi.arch`, as the atuin, lazygit and glab installers already do.

**[Low] Duplication instead of shared templates or data:**
- Issue: The same content is maintained in several places:
  - `home/private_dot_mozilla/private_firefox/private_fabiosouzadev.default/user.js.tmpl` and `.../private_fabiosouzadev.dev-edition-default/user.js.tmpl` are identical apart from whitespace (290 lines each).
  - The omarchy and Itaú blocks of `home/.chezmoiignore.tmpl` (lines 89-135 and 137-185) are about 45-line near-copies.
  - Three Synapse log configs are byte-identical.
  - The Zup OmniRoute key switch is repeated in 5 templates: `home/dot_claude/settings.json.tmpl:1-4`, `home/dot_codex/auth.json.tmpl:2-5`, `home/dot_zshrc.d/605-omniroute.zsh.tmpl:3-6`, `home/dot_zshrc.d/604-openclaude.zsh.tmpl`, `home/private_dot_config/opencode/opencode.json.tmpl`.
  - Domains and URLs are repeated across `Caddyfile.tmpl`, the compose files, `home/dot_hermes/config.yaml.tmpl`, `home/dot_hindsight/coding-agent.json.tmpl` and `home/AppData/Roaming/devin/mcp_config.json.tmpl`.
- Files: listed above
- Impact: Every change has to be made in N places, and copies drift. For example, the Devin config does not apply the per-workplace key switch.
- Fix approach:
  - Move shared bodies to `home/.chezmoitemplates/` (for example `firefox/user.js`, `omniroute/api_key`) and include them.
  - Put endpoints in data, for example `home/.chezmoidata/vps/endpoints.yaml` with `domain`, `omniroute_api_url` and `hindsight_url`.
  - Merge the two ignore blocks behind one `{{ if or ... }}` condition.

**[Low] Many `.tmpl` files contain no template expressions:**
- Issue: 54 of the 84 `.tmpl` files outside `.chezmoiscripts/` and `.chezmoiexternals/` contain no template expressions. Examples:
  - `home/dot_hermes/config.yaml.tmpl` (2,590 lines)
  - All of `home/dot_local/opt/stacks/caddy/`
  - 9 compose files
  - `home/dot_m2/settings.xml.tmpl`
  - `home/dot_qwen/settings.json.tmpl`
  - `home/private_dot_ssh/private_known_hosts.tmpl`
  - The suffix is there, but domains, the IP and paths are literal.
- Files: listed above
- Impact: Any literal `{{` added by upstream text (for example a future Hermes default config) breaks `chezmoi apply`. The suffix suggests these files are parameterized when they are not.
- Fix approach: Drop `.tmpl` where nothing varies. Elsewhere, replace literals with data keys.

**[Low] Very large copied config and shell scripts:**
- Issue: The biggest files are hard to maintain:
  - `home/dot_hermes/config.yaml.tmpl` (2,590 lines) is a verbatim copy of the upstream default config, comments included.
  - `home/dot_local/bin/executable_omniroute-sync` (1,670 lines) and `home/dot_local/bin/executable_hermes-sync` (336 lines) are bash with embedded Python heredocs.
- Files: listed above
- Impact: Hermes upgrades produce huge diffs that hide real changes. Stale paths and comments survive in the sync scripts (Known Bugs 2-4).
- Fix approach: Keep a minimal Hermes overrides file containing only non-default keys. Move the sync logic into a single Python module with tests.

## Known Bugs

**1. `github_latest_tag` reports success when the GitHub API call fails:**
- Symptoms: On a network error, HTTP error or rate limit, the function prints an error and runs `return 0`. Callers then continue with an empty version and fail later on a malformed download URL.
- Files:
  - The function: `home/.chezmoitemplates/common/script_release_helpers:157-160` (introduced in `48db9b8`; `gitlab_latest_tag` at line 200 correctly returns `1`).
  - Callers: `home/.chezmoiscripts/unix/run_once_after_536-install-atuin.sh.tmpl:37`, `home/.chezmoiscripts/unix/run_once_after_529-install-lazygit.sh.tmpl:38`, `home/.chezmoiscripts/linux/run_once_after_504-install-ollama.sh.tmpl:23`, `home/.chezmoiscripts/darwin/run_once_after_504-install-ollama-darwin.sh.tmpl:13`.
- Trigger: Exceed the anonymous GitHub API limit of 60 requests per hour, or apply while offline.
- Workaround: Export `GITHUB_TOKEN` before applying. The fix is `return 1`.

**2. `hermes-sync` writes a broken skills manifest:**
- Symptoms: `skills-manifest.tsv` holds only one line and no header, and it lists categories, not skills.
- Files: `home/dot_local/bin/executable_hermes-sync:183-203`. `out.write_text(...)` inside the loop overwrites the file on every iteration, and the loop walks `skills/<category>` instead of `skills/<category>/<skill>`.
- Trigger: `hermes-sync export` or `hermes-sync push`.
- Workaround: None. Open the file once and write all rows, or use `rglob('SKILL.md')`.

**3. `hermes-sync push` does not back up what its header promises:**
- Symptoms: The header (lines 6-12) lists `config.yaml`, `cron/jobs.json`, `gateway_state.json`, `sync/manifest.json`, `sync/kanban-config.sql` and `sync/skills-manifest.tsv`. Only the 5 files in `ENCRYPTED_FILES` are added. The kanban SQL is generated but never reaches the repo, so `hermes-sync pull` on a new host has nothing to restore.
- Files: `home/dot_local/bin/executable_hermes-sync:34-40,229-243,315-324`
- Trigger: `hermes-sync push`, followed by `hermes-sync pull` on a fresh host.
- Workaround: Run `chezmoi add --encrypt` manually on `~/.hermes/sync/*`.

**4. The sync `doctor` safety checks look in paths that do not exist and always pass:**
- Symptoms: `hermes-sync doctor` and `omniroute-sync doctor` print success even when forbidden blobs (SQLite DBs, sessions, logs, tarballs) are in the source.
- Files:
  - `home/dot_local/bin/executable_hermes-sync:43-53,271` checks `home/private_dot_hermes/`, but the source uses `home/dot_hermes/`.
  - `home/dot_local/bin/executable_omniroute-sync:142-152,1089` checks `home/private_dot_omniroute/`, but the state lives in `home/dot_local/opt/stacks/omniroute/`.
  - `omniroute-sync`'s `source_root` (lines 228-230) does not strip the trailing `/home` that `chezmoi source-path` returns under `.chezmoiroot`, so it checks `<repo>/home/home/...`.
- Trigger: Any `doctor` run.
- Workaround: None. Point the patterns at the real source paths and reuse the `sed 's#/home$##'` from `hermes-sync`.

**5. The Termux SSH setup never finds the key:**
- Symptoms: `run_once_after_100-termux-ssh-setup` always prints "Chave SSH não encontrada" and exits 0.
- Files: `home/.chezmoiscripts/termux/run_once_after_100-termux-ssh-setup.sh.tmpl:11` and `home/.chezmoidata/termux/data.yaml:30` use the source-state name `private_readonly_ssh-key-oracle-dev-2.key`. chezmoi writes the target as `~/.ssh/ssh-key-oracle-dev-2.key`. `data.yaml:28` also still points at `fabiosouzadev.duckdns.org`, while the primary domain is now `mywire.org`.
- Trigger: A first `chezmoi apply` on Termux.
- Workaround: Run `ssh -i ~/.ssh/ssh-key-oracle-dev-2.key ...` manually.

**6. The `vps` SSH host alias that several commands depend on is not managed:**
- Symptoms: `ssh vps`, `vps-update`, `vps-logs`, `vps-status`, `termux-sync` and the `termux-backup` rsync all fail with "Could not resolve hostname vps".
- Files: `home/dot_zshrc.d/termux.zsh.tmpl:31-33,116,136,143`. `home/private_dot_ssh/` has no `config`; `config.tmpl` was removed in `85680dd`.
- Trigger: A fresh machine.
- Workaround: Hand-write `~/.ssh/config`. The fix is to manage `home/private_dot_ssh/config.tmpl` with `Host vps` and the `IdentityFile`.

**7. `clone_or_update` never updates:**
- Symptoms: Existing repos are never pulled, and the script prints "Pull failed: <repo>" for each one.
- Files: `home/.chezmoiscripts/unix/run_onchange_after_605-clone-my-repos.sh.tmpl:47-59`
- Trigger: Any re-run when `home/.chezmoidata/repos.json` changes.
- Workaround: None. Implement `git -C "$target" pull --ff-only || warn ...`.

**8. AI-tool `package` fields embed CLI arguments that npm treats as packages:**
- Symptoms: For the `hindsight-coding-agent` entry, `npm install -g @vectorize-io/hindsight-coding-agents install all` also installs unrelated global npm packages named `install` and `all`. For `gsd-core`, npm receives installer flags (`--all --global`) instead of the GSD installer.
- Files: `home/.chezmoidata/ai_tools.yaml:42-47`, rendered by `home/.chezmoiscripts/unix/run_once_after_590-install-ai-tools.sh.tmpl:25`
- Trigger: Any apply that runs script 590.
- Workaround: None. Split `package` from a separate `post_install` command (`npx ... install all`).

**9. Host-level installs collide with the Docker stacks on the VPS:**
- Symptoms: Several services try to bind the same host ports:
  - `run_once_after_530-install-caddy.sh.tmpl:13-19` installs host Caddy from apt, which starts on :80. The `caddy` container also needs 80/443.
  - `run_once_after_532-install-camofox.sh.tmpl:34-37` installs host camofox and tries to enable a `camofox.service` that the repo does not ship. The `camofox` container publishes 9377.
  - The user units `hermes-dashboard.service.tmpl:13` (9119) and `omniroute.service.tmpl` (OmniRoute's ports) are deployed to every Linux host. No script enables them, but if enabled they would collide with ports the Caddy container publishes.
  - Caddy and Uptime Kuma both publish 3001 (M3).
- Files: `home/.chezmoiscripts/vps/run_once_after_530-install-caddy.sh.tmpl`, `home/.chezmoiscripts/vps/run_once_after_532-install-camofox.sh.tmpl`, `home/private_dot_config/private_systemd/private_user/hermes-dashboard.service.tmpl`, `home/private_dot_config/private_systemd/private_user/omniroute.service.tmpl`, `home/dot_local/opt/stacks/caddy/compose.yaml.tmpl:41`, `home/dot_local/opt/stacks/uptime-kuma/compose.yaml.tmpl:9-10`
- Trigger: Fresh VPS bootstrap, or `docker compose up` after the scripts run.
- Workaround: Stop and disable the host services manually. The fix is to choose one deployment mode per service and delete the other.

**10. The `chezmoi diff` pager is hard-coded to `delta`:**
- Symptoms: On Windows, `chezmoi diff` fails or shows no output when `delta` is not installed, and no Windows package list installs it. The computed `$pager` ("less -R" on Windows) is only exported as data and never used.
- Files: `home/.chezmoi.yaml.tmpl:216-221,297-299`; `home/.chezmoidata/windows/packages.yaml`
- Trigger: `chezmoi diff` on Windows.
- Workaround: `chezmoi --no-pager diff`. The fix is `pager: {{ $pager }}`.

**11. The swap script checks for the btrfs tool, not the filesystem, and recreates the swapfile on every run:**
- Symptoms:
  - On an ext4 root with `btrfs-progs` installed, `btrfs filesystem mkswapfile` fails and aborts the apply (`set -e`).
  - Each run deletes `/swapfile` after `swapoff -a`, which risks an OOM on a loaded machine.
- Files: `home/.chezmoiscripts/linux/run_once_before_102-configure-swapfile-zram.sh.tmpl:22,70-86`
- Trigger: Any change to the rendered script.
- Workaround: None. Test `stat -f -c %T /`, and skip when a correct swapfile already exists.

**12. `099-zshenv` exports `DISPLAY=:0` and `XAUTHORITY` unconditionally:**
- Symptoms: This breaks SSH X forwarding. It also makes `guiAvailable` true in any later `chezmoi init` run from zsh on a headless Linux host (`home/.chezmoi.yaml.tmpl:89,110`). That disables the "Ubuntu + `ubuntu` user + SSH + no GUI" VPS rule at line 122.
- Files: `home/dot_zshrc.d/099-zshenv.zsh.tmpl:4-5`
- Trigger: Run `chezmoi init` from zsh on the VPS or another server.
- Workaround: `CHEZMOI_VPS=1 chezmoi init`. The fix is to set `DISPLAY` only when it is unset and `.settings.guiAvailable` is true.

**13. Termux loads the full desktop zsh stack and then its own stack:**
- Symptoms:
  - zinit is sourced twice, two plugins load twice, and `compinit` runs at least three times.
  - starship loads even though `termux.zsh` says "sem starship".
  - gh-r binaries are downloaded on Android.
  - Shell startup is slow.
- Files: `home/dot_zshrc.d/100-install-zinit.zsh.tmpl`, `home/dot_zshrc.d/101-zinit-plugins.zsh.tmpl:4-50`, `home/dot_zshrc.d/999-autoload-compinit.zsh.tmpl:1-2`, `home/dot_zshrc.d/termux.zsh.tmpl:41-54,160-162`
- Trigger: Open a shell on Termux.
- Workaround: None. Gate modules 100, 101 and 999 with `{{ if not .settings.termux }}`, or ignore them for Termux in `home/.chezmoiignore.tmpl`.

**14. The Ubuntu `.deb` loop neither skips installed packages nor checks for a URL:**
- Symptoms: Packages are re-downloaded and reinstalled on every run. When an entry has no `url`, `dpkg -i ""` fails and is masked by `apt-get install -f`, and the loop still reports "Installed".
- Files: `home/.chezmoiscripts/linux/run_onchange_before_202-install-ubuntu-packages.sh.tmpl:133-157`
- Trigger: Any change to the Ubuntu package data.
- Workaround: None. Add `continue` after the installed check, and fail when there is no `url`.

**15. Typo in the omarchy ignore block:**
- Symptoms: The omarchy block ignores `.config/dusnt/**`, so `.config/dunst/` is still applied on omarchy.
- Files: `home/.chezmoiignore.tmpl:102`
- Trigger: Applying on an omarchy host.
- Workaround: Correct it to `.config/dunst/**`.

## Security Considerations

**[High] Plaintext LinkedIn session cookie committed to a possibly public repo:**
- Risk: Line 60 of a Hermes skill is a real Netscape-format cookie line for `.linkedin.com`, name `li_at`. Its expiry field is 2027-11-23, so it has not expired and must be treated as live: anyone with it can take over the LinkedIn session. It was introduced in `d481658` (2026-11-23). Line 37 of the same file is only a placeholder.
- Files: `home/dot_hermes/skills/devops/linkedin-camofox-cookie-import/SKILL.md.tmpl` (line 60). Plaintext. The proper encrypted copy is `home/dot_camofox/cookies/encrypted_linkedin.txt.asc`.
- Current mitigation: None.
- Recommendations:
  1. Invalidate the session now: sign out of all sessions or change the LinkedIn password.
  2. Replace the line with an obvious placeholder.
  3. Purge it from history with `git filter-repo` and force-push to Codeberg and the GitHub mirror.
  4. Treat the value as public regardless, since clones may exist. The README Quick Start pulls anonymously from the GitHub mirror, which implies the mirror is public.

**[High] Historical plaintext secrets remain in Git history:**
- Risk: Plaintext API keys were committed in OmniRoute client configs and in a Hermes skill, then removed. They can still be read from history on Codeberg and on any mirror or clone:
  - `home/dot_claude/settings.json.tmpl`: added in `5e58d4a`, removed in `a04cd34` (2026-06).
  - `home/private_dot_openclaude.json.tmpl`: `b235eae` to `a67de75` (2026-07).
  - `home/private_dot_hermes/private_skills/devops/vps-ai-stack/private_SKILL.md`: `3df5df3` to `b1e37af` (2026-08 to 2026-10).
  - Earlier `.age`-encrypted copies of secrets (for example `home/private_dot_ssh/encrypted_private_readonly_zup_ed25519.age` and `home/dot_omniroute/encrypted_storage.sqlite.age`) stay decryptable by the old age identity. The switch to GPG happened in `2941f72` (2026-06-11).
  - Every past revision of every `.asc` file (30 revisions of the OmniRoute `.env`, 12 of `config.sql`) is decryptable by the current GPG key forever.
- Files: Git history (paths above)
- Current mitigation: The current files use `include | decrypt` for these keys.
- Recommendations:
  - Confirm those OmniRoute keys are revoked in the OmniRoute dashboard.
  - Destroy or retire the old age identity.
  - Rotate any secret that existed before `2941f72`.
  - Consider a history rewrite together with the LinkedIn purge.

**[High] VPS admin and service endpoints are reachable over plain HTTP on all interfaces:**
- Risk:
  - Caddy publishes 3001, 6333, 8008, 8084, 8085, 8642, 9119, 9999, 20128, 20129 and 20132 with `http://:<port>` site blocks: no TLS, and no auth added by Caddy.
  - Camofox publishes its API, noVNC and VNC (`VNC_BIND=0.0.0.0`). Dockge publishes 5001 with `DOCKGE_ENABLE_CONSOLE=true` and `docker.sock` mounted. Uptime Kuma also mounts `docker.sock`.
  - Docker-published ports bypass `ufw`, so the only barrier is the unversioned Oracle security list.
  - Hermes dashboard auth cannot be verified from the plaintext config. `basic_auth` is gone, so auth depends on `HERMES_DASHBOARD_OAUTH_*` or `HERMES_DASHBOARD_OIDC_*` values inside the encrypted `.env`. The dashboard sits in front of an agent with terminal, code-execution and computer-use toolsets.
  - OpenKnowledge is public (`OK_ALLOW_EXTERNAL: "1"`) and the Hermes MCP client connects to it with no credentials. It holds a Codeberg deploy key.
- Files:
  - `home/dot_local/opt/stacks/caddy/compose.yaml.tmpl:37-51`, `home/dot_local/opt/stacks/caddy/Caddyfile.tmpl`
  - `home/dot_local/opt/stacks/camofox/compose.yaml.tmpl:6,13,36-37`
  - `home/dot_local/opt/dockge/compose.yaml.tmpl:6-10,28`, `home/dot_local/opt/stacks/uptime-kuma/compose.yaml.tmpl:8`
  - `home/dot_local/opt/stacks/hermes/compose.yaml.tmpl:22`, `home/dot_hermes/config.yaml.tmpl:1754-1760,2582-2583`
  - `home/dot_local/opt/stacks/openknowledge/compose.yaml.tmpl:16-17`
- Current mitigation: HTTPS hostnames exist for every service. `REQUIRE_API_KEY=true` is set on OmniRoute and an API key on Qdrant.
- Recommendations:
  - Publish only 80/443 and remove every `http://:<port>` block.
  - Bind admin UIs (Dockge, the Camofox VNC, the Hermes dashboard) to `127.0.0.1` or the Tailscale IP.
  - Put `docker-socket-proxy` (read-only) in front of Uptime Kuma.
  - Confirm and version the dashboard auth; add Caddy `basic_auth` or forward-auth for Hermes and OpenKnowledge.
  - Version the security-list rules.

**[High] The OmniRoute API key and prompts travel over plain HTTP:**
- Risk: Four clients send `Authorization` and prompt content to `http://<VPS public IP>:20129/v1`. The HTTPS route `omniroute-api.fabiosouzadev.mywire.org` already exists (`Caddyfile.tmpl:80`).
- Files: `home/dot_claude/settings.json.tmpl:7-8`, `home/dot_codex/private_config.toml.tmpl:13-14`, `home/private_dot_config/opencode/opencode.json.tmpl:19-20`, `home/dot_zshrc.d/604-openclaude.zsh.tmpl:116-117`
- Current mitigation: The key value itself is templated from `home/dot_keys/encrypted_omniroute-key.txt.asc`, or `encrypted_omniroute-key-zup.txt.asc` on Zup.
- Recommendations: Use one data key, for example `.vps.omniroute_api_url` set to the HTTPS URL, in all four files. Then remove 20129 from the Caddy port list.

**[High] Secret sprawl: almost every machine decrypts almost every secret, under a single key:**
- Risk: `home/.chezmoiignore.tmpl` scopes by OS and profile but not by secret:
  - On every machine that is not omarchy or Itaú (personal desktops, the Zup WSL laptop, macOS, the Termux phone), `.local/opt/stacks/**` is decrypted. That covers:
    - Every stack `.env`.
    - The Synapse signing key, `form_secret`, `macaroon_secret_key` and `registration_shared_secret`.
    - The OpenKnowledge Codeberg deploy key.
    - `restore/config.sql`, which contains the OmniRoute tables `api_keys`, `provider_connections`, `cloud_agent_credentials`, `relay_tokens`, `webhooks` and `key_value` (see `home/dot_local/bin/executable_omniroute-sync:158-215`).
  - On every machine, including the Itaú workstation, chezmoi decrypts:
    - `.ssh/**`: the personal, VPS, Zup, Itaú and Oracle private keys.
    - `.keys/**`.
    - `.hermes/**`: `.env`, the Google token and the Matrix recovery key.
    - `.camofox/cookies`.
    - `.hindsight/coding-agent.json`.
    - `.wakatime.cfg`.
  - Only the `hermes-sync` and `omniroute-sync` binaries are VPS-only (lines 82-86).
  - All 44 files share one GPG recipient (`home/.chezmoi.yaml.tmpl:290-295`). That key is also the Itaú commit-signing key (`home/private_dot_config/git/config.itau.inc.tmpl:9`), so the key that unlocks every secret has to live on a corporate-managed device.
  - Losing that device, or a compromised corporate endpoint, exposes everything.
- Files: `home/.chezmoiignore.tmpl`, `home/.chezmoi.yaml.tmpl:290-295`, `home/private_dot_config/git/config.itau.inc.tmpl:9`
- Current mitigation: Itaú and omarchy ignore `.local/**`, `.aws/**`, `.zshrc.d/**`, `.config/**` subsets, `.coderabbit/**` and `.zup-worker/**`.
- Recommendations:
  - Switch the ignore rules to an allow-list per profile:
    - `.local/opt/stacks/**`, `.hermes/**` and `.camofox/**` only when `.settings.vps` is true.
    - Work keys only on that workplace.
    - Nothing personal on Itaú except what the Devin config needs.
  - Use separate encryption identities per trust zone: a separate age or GPG key for the VPS and work sets, or a password manager via chezmoi's `rbw` functions (`home/private_dot_config/rbw/config.json` already exists).
  - Keep an offline backup of the primary key.

**[Medium] Personal credentials, with TLS verification disabled, on the Itaú corporate workstation:**
- Risk:
  - Commit `ce9a25a` removed `AppData/**` from the Itaú ignore block. The Devin MCP config now decrypts the personal Hindsight token (`personal` server, `X-Bank-Id: personal-bank`), the personal OmniRoute key and the `bulk-metadata-edit` OAuth client ID onto that machine.
  - Corporate code and context can then be retained into a personal memory bank. That is a data-loss-prevention and policy risk.
  - `NODE_TLS_REJECT_UNAUTHORIZED=0` (lines 15, 43) and `npm_config_strict_ssl=false` (line 44) turn off TLS checks for two MCP servers.
  - `http.sslVerify = false` applies to every Git HTTPS remote on Itaú, including pushes of this repo to Codeberg.
- Files: `home/AppData/Roaming/devin/mcp_config.json.tmpl:1-3,15,19-33,43-44,55`; `home/private_dot_config/git/config.itau.inc.tmpl:10-11`; `home/.chezmoiignore.tmpl:137-185`
- Current mitigation: The token values are templated from `home/dot_keys/encrypted_hindsight-key.txt.asc`, `encrypted_omniroute-key.txt.asc` and `encrypted_bulk-metadata-edit-key.txt.asc`.
- Recommendations:
  - Issue Itaú-specific OmniRoute and Hindsight keys that can be revoked independently, the same way `encrypted_omniroute-key-zup.txt.asc` exists for Zup.
  - Use a work-only Hindsight bank.
  - Replace the TLS bypasses with the corporate CA bundle (`NODE_EXTRA_CA_CERTS`, `http.sslCAInfo`).

**[Medium] Plaintext, expired AWS CodeArtifact token in the Maven settings:**
- Risk: `<password>` in a `<server>` block for the client's CodeArtifact repository is a literal token. It was issued 2026-06-25 and expired 2026-06-26 (a 12-hour token), and was added in `7a255db`. The file has no template expressions, so the next refresh will leak again. It also exposes the client's AWS account ID and repository domain. The file is deployed everywhere except Itaú and omarchy.
- Files: `home/dot_m2/settings.xml.tmpl` (line 12, plaintext)
- Current mitigation: The token has expired.
- Recommendations:
  - Use `<password>${env.CODEARTIFACT_AUTH_TOKEN}</password>` and generate the variable with `aws codeartifact get-authorization-token` in a Zup-only zsh module.
  - Gate `.m2/**` to `workplace = Zup`.
  - Purge the file from history together with the LinkedIn cookie.

**[Medium] Decrypted secrets are written with default (world-readable) permissions:**
- Risk:
  - 27 of the 44 encrypted files have no `private_` in their own name or in any parent directory, so the decrypted copies get default permissions (0644 under the usual umask 022). These include:
    - `home/dot_keys/*`
    - Every `home/dot_local/opt/stacks/*/encrypted_dot_env.asc`
    - The Synapse secrets and signing keys
    - `home/dot_camofox/cookies/encrypted_linkedin.txt.asc`
    - `home/dot_zshrc.d/encrypted_{300,403,404,405}-*.zsh.asc`
  - Seven templates that embed decrypted values have the same problem:
    - `home/dot_codex/auth.json.tmpl`
    - `home/dot_claude/settings.json.tmpl`
    - `home/dot_hindsight/coding-agent.json.tmpl`
    - `home/dot_zshrc.d/604-openclaude.zsh.tmpl`
    - `home/dot_zshrc.d/605-omniroute.zsh.tmpl`
    - `home/dot_local/opt/stacks/synapse/data/homeserver.yaml.tmpl`
    - `home/AppData/Roaming/devin/mcp_config.json.tmpl`
- Files: listed above
- Current mitigation: Files under `private_dot_config/`, `private_dot_ssh/` and `home/dot_hermes/encrypted_private_*` are protected.
- Recommendations: Add `private_` to every encrypted file and to every template that calls `decrypt`. Make `dot_keys` and `dot_zshrc.d` into `private_dot_keys` and `private_dot_zshrc.d`. For container-read files, use 0640 with the container's GID.

**[Medium] Corporate and client infrastructure metadata in a public repo:**
- Risk: The repo names internal systems of employers and clients:
  - Itaú internal npm registry and agent-gateway hostnames, and internal npm scopes: `home/AppData/Roaming/devin/mcp_config.json.tmpl:38,45,48,53`.
  - The Claro AWS account ID and SSO start URL: `home/dot_aws/private_config.tmpl:1-5`.
  - The CodeArtifact domain: `home/dot_m2/settings.xml.tmpl:10,27,40`.
  - The Claro GitLab host: `home/private_dot_config/glab-cli/private_config.yml.tmpl:80,85`.
  - Work repository paths: `home/.chezmoidata/repos.json:27-50`.
  - Two corporate machine hostnames: `home/.chezmoi.yaml.tmpl:56-59`.
- Files: listed above
- Current mitigation: None.
- Recommendations: Move work-only files into encrypted files or a private overlay. chezmoi can include encrypted data, or use a separate private repo for work. Gate them by `.settings.workplace`.

**[Medium] Unpinned remote code runs at apply time (supply chain):**
- Risk: 15 `curl | sh` installers run unverified scripts on every first apply:
  - Scripts: `home/.chezmoiscripts/unix/run_once_after_503-install-mise.sh.tmpl:24`, `run_once_after_524-install-cursor-cli.sh.tmpl:10`, `run_once_after_556-configure-tailscale.sh.tmpl:21`, `home/.chezmoiscripts/linux/run_once_before_207-install-nix.sh.tmpl:16`, `run_once_after_504-install-ollama.sh.tmpl:82`.
  - Ten more entries in `home/.chezmoidata/ai_tools.yaml:49-91`, including a branch-head raw script for `beads` and third-party domains such as `bob.ibm.com`, `herdr.dev` and `pi.dev`.
  - npm installs use `@latest`, and `@github/copilot@prerelease` (`ai_tools.yaml:16`).
  - The host camofox install uses `camofox-browser@latest` (`vps/run_once_after_532-install-camofox.sh.tmpl:34`).
  - Externals track `main`/`master` heads with no checksum: `home/.chezmoiexternals/{atuin,git,i3,tmux,wallpapers}.toml.tmpl`.
  - mise silences a flagged dependency with `trust_policy_excludes` (`home/private_dot_config/mise/config.toml.tmpl:9`).
- Files: listed above
- Current mitigation: jq has a SHA-256-pinned fallback (`home/.chezmoitemplates/common/script_release_helpers:40-62`).
- Recommendations:
  - Prefer package managers or mise (`aqua:`/`ubi:` backends with checksums).
  - Pin versions and commit SHAs for externals, and add `checksum.sha256` where chezmoi supports it.
  - Audit and trim the AI CLI list.

**[Medium] OmniRoute dashboard can reveal provider keys:**
- Risk: Together with the public HTTP port 20128, one compromised dashboard session can read every provider key.
- Files: `home/dot_local/opt/stacks/omniroute/compose.yaml.tmpl:36` (`ALLOW_API_KEY_REVEAL=true`)
- Current mitigation: `REQUIRE_API_KEY=true`
- Recommendations: Set `ALLOW_API_KEY_REVEAL=false`. Reach the dashboard only via HTTPS or Tailscale.

**[Low] Agent safety prompts disabled and telemetry enabled:**
- Risk: AI agents run destructive actions without confirmation on every machine, including the Zup laptop:
  - Claude Code: `"skipDangerousModePermissionPrompt": true` (`home/dot_claude/settings.json.tmpl:236`).
  - Hermes: `approvals.destructive_slash_confirm: false` and `mcp_reload_confirm: false` (`home/dot_hermes/config.yaml.tmpl:2584-2586`).
  - Telemetry is on:
    - Hermes `telemetry.shared_metrics.enabled/send: true` (`home/dot_hermes/config.yaml.tmpl:2340-2343`).
    - Camofox crash reports (`home/dot_local/opt/stacks/camofox/compose.yaml.tmpl:35`).
    - Hindsight coding-agent `autoUpdate: true` (`home/dot_hindsight/coding-agent.json.tmpl:42`).
- Files: listed above
- Current mitigation: Claude `permissions.deny` blocks reads of `.env`, `.env.*` and `.secrets` (lines 23-27 and 230-234).
- Recommendations: Re-enable the confirmations on work profiles at least. Make telemetry opt-in per profile.

**[Low] Synapse URL-preview blocklist is shorter than Synapse's recommended list:**
- Risk: `url_preview_ip_range_blacklist` lists only RFC 1918 ranges and loopback. Missing:
  - `169.254.0.0/16`, the link-local range that includes the cloud metadata endpoint.
  - `100.64.0.0/10`, the CGNAT/Tailscale range.
  - IPv6 private ranges.
- Files: `home/dot_local/opt/stacks/synapse/data/homeserver.yaml.tmpl:69-74`
- Current mitigation: Synapse's default `ip_range_blacklist` may also apply. Verify it against the running version.
- Recommendations: Copy Synapse's full recommended block list into the template.

**[Low] Nothing guards against committing secrets:**
- Risk:
  - `.gitignore` has a single entry, `.claude/`. History shows a committed Python venv and cache files under `home/private_dot_hermes/private_skills/productivity/job-triage/venv/`.
  - The sync helpers recommend `git add .` and `git push` straight to the public remotes: `home/dot_zshrc.d/606-hermes.zsh.tmpl:27`, `home/dot_local/bin/executable_hermes-sync:309`, `home/dot_local/bin/executable_omniroute-sync:1644-1646`.
  - There is no gitleaks or pre-commit hook.
- Files: listed above
- Current mitigation: None.
- Recommendations:
  - Add `.gitignore` patterns: `.env`, `*.env`, `*.sqlite*`, `*.db`, `venv/`, `.venv/`, `node_modules/`, `__pycache__/`, `*.save`, `*.bak`.
  - Add a gitleaks pre-commit hook and a CI step.
  - Make the sync helpers `git add` only the paths they changed.

**[Low] Redis runs without auth:**
- Risk: Any container on `redis-network` can read or flush OmniRoute's quota store.
- Files: `home/dot_local/opt/stacks/redis/compose.yaml.tmpl:14` (`--protected-mode no`, no `requirepass`)
- Current mitigation: Redis joins only `redis-network`, not `edge-network`.
- Recommendations: Add `requirepass` from the encrypted `.env`, or keep it as is and document the network boundary.

## Performance Bottlenecks

**GPG decryption on every `chezmoi apply`, `diff` and `status`:**
- Problem: chezmoi decrypts 44 files (about 1.2 MB of ciphertext) plus 15 template `decrypt` calls on each run. The OmniRoute key alone is decrypted 6 times, in 6 templates.
- Files: `home/**/encrypted_*.asc`; templates listed under "Decrypted secrets are written with default permissions"
- Cause: Each `include | decrypt` spawns a separate `gpg` call. Two blobs (`restore/encrypted_private_config.sql.asc` and the CV PDF) are about 0.5 MB each.
- Improvement path:
  - Move the two large blobs out of the source state.
  - Scope secrets per machine with `.chezmoiignore`, so each machine decrypts only what it uses.
  - Route the OmniRoute key through one shared template in `home/.chezmoitemplates/`, so there is one call site to change.
  - Do not cache decrypted values in the chezmoi config file: that would leave plaintext in `~/.config/chezmoi/chezmoi.yaml`.

**zsh startup:**
- Problem: Opening a shell takes too long, worst on Termux.
- Files: `home/dot_zshrc.d/999-autoload-compinit.zsh.tmpl:1-2`, `home/dot_zshrc.d/101-zinit-plugins.zsh.tmpl:4-11`, `home/dot_zshrc.d/102-history.zsh.tmpl:1-2`, `home/dot_zshrc.d/termux.zsh.tmpl:44-54,161-162`
- Cause:
  - A full `compinit` without `-C` runs after zinit's `zicompinit`.
  - Termux runs both plugin stacks.
  - `HISTSIZE=1000000000` loads the whole history into memory.
- Improvement path: Remove module 999, or use `compinit -C` with a daily dump check. Gate the desktop modules off Termux. Cap `HISTSIZE` at 100k-1M and leave long-term history to atuin.

**Repository growth from encrypted blobs:**
- Problem: `.git` is 39 MB (a 34.9 MiB pack) for about 1.5 MB of tracked text. Each `omniroute-sync push` adds about 0.4 MB of ciphertext that never delta-compresses. History also holds encrypted binaries: a 6 MB `himalaya` executable, a skills tarball and SQLite snapshots.
- Files: `home/dot_local/opt/stacks/omniroute/restore/encrypted_private_config.sql.asc` (12 revisions), `home/dot_local/opt/stacks/omniroute/encrypted_dot_env.asc` (30 revisions), history paths under `home/dot_omniroute/`, `home/private_dot_hermes/` and `home/dot_local/private_share/`
- Cause: The Git repo is used as the backup store.
- Improvement path: Move state backups to restic or rclone outside Git. Optionally rewrite history to drop the dead blobs, coordinated with the secret purge.

**Heavy work on every package-list change:**
- Problem: Any change to `home/.chezmoidata/linux/packages/ubuntu.json` runs a full `apt upgrade -y`. Any change to `home/.chezmoidata/ai_tools.yaml` reinstalls every AI CLI.
- Files: `home/.chezmoiscripts/linux/run_onchange_before_202-install-ubuntu-packages.sh.tmpl:12-15`, `home/.chezmoiscripts/unix/run_once_after_590-install-ai-tools.sh.tmpl`
- Cause: One monolithic script per list.
- Improvement path: Split upgrade from install. Hash each tool entry separately, or skip tools that are already at the wanted version.

## Fragile Areas

**Environment and profile detection (`home/.chezmoi.yaml.tmpl`):**
- Files: `home/.chezmoi.yaml.tmpl:56-59,79,86-136`
- Why fragile:
  - Work machines are recognized by two hard-coded hostnames, so renaming a corporate machine silently turns it into `personal`, with sudo, systemd and every secret.
  - VPS detection depends on hostname patterns, or on "no GUI", which `DISPLAY=:0` from `099-zshenv` defeats.
  - `headless` includes "no TTY" and "WSL", so a non-interactive `chezmoi init` turns off GUI scripts until the next re-init.
  - The username `ubuntu` counts as "container".
  - The values are frozen in `~/.config/chezmoi/chezmoi.yaml` until `chezmoi init` runs again.
- Safe modification: Use `promptStringOnce` or `promptChoiceOnce` for the profile and workplace, with the hostname only as a default. Keep the env overrides. Print the detected profile and review it before the first apply.
- Test coverage: None, since the CI profiles were deleted.

**Files with two writers (an app and chezmoi):**
- Files: `home/dot_hermes/config.yaml.tmpl`, `home/dot_codex/private_config.toml.tmpl`, `home/dot_claude/settings.json.tmpl`, `home/dot_qwen/settings.json.tmpl`, `home/private_dot_mozilla/private_firefox/{installs,profiles}.ini.tmpl`, `home/private_dot_ssh/private_known_hosts.tmpl`
- Why fragile: The app rewrites the file (onboarding flags, trusted hook hashes, installer-generated hooks, newly learned hosts). `chezmoi apply` then reverts it, or the change gets copied back into the repo by hand ("chore(hermes): add config.yaml configs").
- Safe modification: Use `modify_` scripts (for example `chezmoi:modify-template` with `fromJson`/`setValueAtPath`) to own only the managed keys. Never copy a whole app-written file back.
- Test coverage: None.

**VPS stack topology:**
- Files: `home/dot_local/opt/stacks/*/compose.yaml.tmpl`, `home/dot_local/opt/dockge/compose.yaml.tmpl`, `home/.chezmoiscripts/vps/run_once_after_505-install-dockge.sh.tmpl:21`
- Why fragile:
  - The stacks depend on 8 external networks (`edge-network`, `postgres-network`, `redis-network`, `qdrant-network`, `hindsight-network`, `camofox-network`, `openknowledge-network`, `omniroute-network`), and each is created by a different stack. That fixes an undocumented start order.
  - Nothing creates `edge-network`.
  - Nothing installs Docker Engine or the Compose plugin on Ubuntu, and `ubuntu.json` has no docker package. The Dockge script runs `docker compose up -d` under `set -e`, so a fresh VPS apply aborts.
- Safe modification:
  - Add a VPS bootstrap script (Docker repo, the compose plugin, `docker network create` for each network) in the 2xx range.
  - Or merge the stacks into one compose project with `include:`.
  - Document the start order.
- Test coverage: The deleted `ci/compose-config.sh` was the only check.

**Imperative system mutations in scripts:**
- Files: `home/.chezmoiscripts/linux/run_once_before_102-configure-swapfile-zram.sh.tmpl`, `home/.chezmoiscripts/linux/run_once_before_204-init-zsh.sh.tmpl:24-51`
- Why fragile:
  - The swap script tunes every personal Linux host the same way, whatever its hardware: "extreme" sysctl values (`vm.max_map_count=2147483647`, `vm.overcommit_memory=1`), `/etc/fstab` appends and GRUB edits.
  - The zsh script is guarded only by `linux/script_linux_only`. It can run `sudo tee -a /etc/shells` and an interactive `chsh` on any Linux host, including managed ones with no sudo. It also appends an `exec /usr/bin/zsh -l` hook to the unmanaged `~/.profile`, which can break display-manager logins.
- Safe modification: Gate both scripts by `.features.sudo.enabled` and a per-host flag. Manage `~/.profile` as a template instead of appending to it. Make tuning values data per host.
- Test coverage: None.

**Deny-list ignore blocks for restricted hosts:**
- Files: `home/.chezmoiignore.tmpl:89-135,137-185`
- Why fragile: Itaú and omarchy exclude paths one by one, so any new top-level directory is deployed to them by default. That is how `.ssh`, `.keys`, `.hermes`, `.camofox`, `.hindsight` and now `AppData` reach Itaú.
- Safe modification: Invert the logic for restricted profiles: ignore `*` and then un-ignore with `!path`. chezmoi supports negation in `.chezmoiignore`.
- Test coverage: None.

**Malformed template comment that works by accident:**
- Files: `home/private_dot_config/git/config.tmpl:43-47`
- Why fragile: The comment opened at line 43 closes with `/*- }}`, not `*/ -}}`. It only ends at the `*/}}` on line 47, swallowing the `USER CONFIG` comment. Editing line 47 breaks the template.
- Safe modification: Close it with `*/ -}}` on line 45.
- Test coverage: None.

## Scaling Limits

**Single VPS hosting 13 stacks:**
- Current capacity: Only `hermes` (4 GB, 2 CPUs) and `camofox` (3 GB, 2 CPUs) set `deploy.resources.limits`. Ollama, OmniRoute, Postgres, Synapse, Qdrant, Open WebUI, OpenKnowledge, Hindsight, Redis, Caddy and Uptime Kuma do not. Hindsight allows `HINDSIGHT_API_LLM_MAX_CONCURRENT: 32` against an OmniRoute heap of 512 MB.
- Limit: Memory pressure from any unlimited service (CPU Ollama, Synapse) OOM-kills arbitrary neighbors. Everything is one host with no restorable backup (A6).
- Scaling path: Add memory and CPU limits per service. Remove the `ollama` stack from the VPS or give it a hard memory cap. Add backups and a tested restore.

**Git as the state backup channel:**
- Current capacity: 12 `config.sql` revisions and 30 OmniRoute `.env` revisions so far, at about 0.4 MB of on-disk growth per push.
- Limit: Clone time and size on new machines, Termux over mobile data especially, grow without bound. Old ciphertext can never be removed without rewriting history.
- Scaling path: Use restic or rclone to object storage with retention, and keep only pointers or restore docs in Git.

**Hostname and certificate sprawl:**
- Current capacity: Caddy site blocks carry up to 4 hostnames each, plus a plain-HTTP port, across 5 dynamic-DNS domain families. `home/.chezmoidata/termux/data.yaml:28` and `home/private_dot_ssh/private_known_hosts.tmpl` also reference `duckdns`/`mytunnel` hosts.
- Limit: Every alias needs a Let's Encrypt certificate and its DNS record kept alive, and providers can expire free names.
- Scaling path: Keep one canonical domain in data. Put admin services behind Tailscale. Remove the aliases.

## Dependencies at Risk

**OmniRoute (gateway for every AI client):**
- Risk:
  - All of these point at OmniRoute and break when it is down: Claude Code, Codex, OpenCode, OpenClaude, Hermes (`home/dot_hermes/config.yaml.tmpl:2538-2542`), Hindsight's LLM (`home/dot_local/opt/stacks/hindsight/compose.yaml.tmpl:57`) and Open WebUI.
  - The image publisher changed (`diegosouzapw` to `cheaper-inference`). Version references in the repo span `3.8.46`, `3.8.49`, `3.8.51` and `3.8.55`, which shows fast churn.
  - `ARENA_ELO_SYNC` is disabled with "#Erro nesta versão".
- Impact: A single point of failure for all AI tooling.
- Migration plan: Pin the version in one data key. Track the upstream repo. Keep a documented fallback (LiteLLM, or direct provider env vars in the encrypted zsh modules).

**Shared dynamic-DNS hostnames for production endpoints:**
- Risk: Five shared dynamic-DNS domain families (`duckdns.org` plus four others in `Caddyfile.tmpl`) can lapse or be rate-limited. They are hard-coded in clients, including `home/dot_hindsight/coding-agent.json.tmpl:4` and `home/AppData/Roaming/devin/mcp_config.json.tmpl:20,28`.
- Impact: Every client and certificate breaks on a domain change.
- Migration plan: Use one owned domain, stored in data.

**Floating or pre-release tags:**
- Risk: These tags move without notice:
  - `caddy:alpine` (`caddy/compose.yaml.tmpl:33`)
  - `ollama/ollama:latest` (`ollama/compose.yaml.tmpl:3`)
  - `pgvector/pgvector:pg18` (`postgres/compose.yaml.tmpl:4`)
  - Synapse commit-SHA tags (`sha-*`) instead of release tags (`synapse/compose.yaml.tmpl:3`)
  - Neovim `nightly` (`linux/run_once_before_223-compile-nvim.tmpl:18`)
  - yazi `nightly` (`home/.chezmoidata/linux/packages/ubuntu.json:225`)
  - mise `latest` for node, java, go, python, uv and npm tools (`home/private_dot_config/mise/config.toml.tmpl:3-15`)
  - `@inkeep/open-knowledge` without a version (`openknowledge/Dockerfile:11`)
  - `npm install -g @agentmemory/agentmemory` (`vps/run_once_after_531-install-agentmemory.sh.tmpl:24`)
- Impact: Nothing is reproducible, and breakage arrives unannounced.
- Migration plan: Pin versions or digests and update deliberately (Renovate supports compose and mise).

**Hermes Agent configuration schema:**
- Risk: Hermes moves fast (`v0.23.x`), and the repo tracks the full 2,590-line default config.
- Impact: Upgrades rewrite large parts of the file and remove keys silently, as happened with `basic_auth` in `3bb3b57`.
- Migration plan: Keep a minimal overrides file and diff it against the upstream defaults on each upgrade.

## Missing Critical Features

**Automated validation:**
- Problem: There is no CI in the tree: no render check per profile, no shellcheck, no `docker compose config`, no `caddy validate`.
- Blocks: Safe refactors. Nothing would catch the Known Bugs before they reach `main`.

**Secret scanning:**
- Problem: There is no gitleaks or trufflehog in a pre-commit hook or in CI, and `.gitignore` has a single entry (`.claude/`).
- Blocks: Catching the next plaintext cookie or token before it reaches the public remotes.

**Backups of the VPS data (A6):**
- Problem: Postgres (Synapse, Hindsight), Qdrant and the Docker volumes for Open WebUI, OpenKnowledge, Uptime Kuma and Dockge have no backup and no restore test.
- Blocks: Recovering from disk or instance loss, and migrating the VPS.

**A reproducible VPS bootstrap:**
- Problem: These steps are all manual and unversioned:
  - Docker installation.
  - Docker network creation.
  - Oracle security-list rules.
  - DNS records.
  - Uptime Kuma monitors.
  - Open WebUI connections.
  - The units `agentmemory.service` and `camofox.service`.
- Blocks: Rebuilding the VPS from `chezmoi init --apply` alone.

**Per-machine secret scoping and separate keys:**
- Problem: There is no allow-list of which encrypted targets each profile receives, and one key decrypts everything (see Security Considerations).
- Blocks: Keeping personal secrets off corporate devices, and revoking one device without rotating everything.

**Managed SSH client config and a clear bootstrap path:**
- Problem: Several bootstrap pieces are missing:
  - `home/private_dot_ssh/config.tmpl` is absent.
  - `README.md` does not explain importing the GPG key before `init --apply`, although line 44 says the apply fails without it.
  - There is no `home/.chezmoiversion` pinning a minimum chezmoi version.
- Blocks:
  - The first apply on a new machine fails partway (encrypted files, SSH clones in `run_onchange_after_605`, `chsh` prompts).
  - The `vps` aliases do not work.

## Test Coverage Gaps

**Template rendering per profile:**
- What's not tested: Whether every `.tmpl` and script renders for linux-arch, linux-user (Zup WSL), vps, macos, termux, windows and Itaú.
- Files: `home/**/*.tmpl`, `home/.chezmoi.yaml.tmpl`
- Risk: A missing key (`missingkey=error`) aborts `chezmoi apply` on only the affected platform, as with A4 and A5.
- Priority: High

**Secret scope per profile:**
- What's not tested: Which `encrypted_*` targets and `decrypt` templates each profile receives.
- Files: `home/.chezmoiignore.tmpl`
- Risk: New secrets silently reach corporate devices or the phone (see `ce9a25a`).
- Priority: High

**Static analysis of scripts and stacks:**
- What's not tested: shellcheck on the rendered bash, PSScriptAnalyzer on `home/.chezmoiscripts/windows/*.ps1.tmpl`, `docker compose config -q` on the 13 stacks plus Dockge, and `caddy validate` on `Caddyfile.tmpl`.
- Files: `home/.chezmoiscripts/**`, `home/dot_local/opt/**`
- Risk: Syntax and port errors surface only on the VPS.
- Priority: Medium

**Release helpers and sync tools:**
- What's not tested: The `github_latest_tag` and `gitlab_latest_tag` failure paths, plus `hermes-sync` and `omniroute-sync` (export, push and doctor against a temp source dir).
- Files: `home/.chezmoitemplates/common/script_release_helpers`, `home/dot_local/bin/executable_hermes-sync`, `home/dot_local/bin/executable_omniroute-sync`
- Risk: Silent failures like Known Bugs 1-4 go unnoticed, and backups are silently incomplete.
- Priority: Medium

**Fresh-machine bootstrap:**
- What's not tested: `chezmoi init --apply` in a clean Ubuntu or Arch container with a test GPG key and fixture secrets.
- Files: `README.md` Quick Start, `home/.chezmoiscripts/**`
- Risk: Ordering problems break the first apply. Examples: SSH clones before keys work, Docker missing on the VPS, the `chsh` prompt.
- Priority: Medium

---

*Concerns audit: 2026-12-10*
