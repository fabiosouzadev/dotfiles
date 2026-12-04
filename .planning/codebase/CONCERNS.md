---
last_mapped_commit: 03c540a4562c5dfb137d0506d41f080e78b910d4
last_mapped_at: 2026-12-04
---
# Codebase Concerns

**Analysis Date:** 2026-12-04

Scope: chezmoi source in `home/`, the VPS stacks in `home/dot_local/opt/`, the CI battery in `ci/` and `.forgejo/workflows/validate.yml`. Requirement IDs refer to `.planning/REQUIREMENTS.md` and phases to `.planning/ROADMAP.md`. Phase 1 (APPLY-01..06, REL-04, REL-05) is complete and guarded by CI; its fixes (A4, A5, M2, M4, B7, M7, M8 in `docs/pontos-de-atencao.md`) are not repeated here. "Not covered" means no v1 requirement owns the item. Agents never read, decrypt, edit or recreate `encrypted_*.asc`; any fix below that renames, deletes or changes an encrypted file is a manual user step.

## Tech Debt

**User docs and GSD state describe an older codebase (Medium):**
- Issue: `docs/pontos-de-atencao.md` (revised 2026-11-24, before Phase 1) still lists A4, A5, M2, M4, M7, M8 and B7 as open, describes M9 as a plain-HTTP client on port 8888 (the client now uses the HTTPS hostname plus the D-09 route), B5 as an 8 GB heap (now 512 MB) and B9 with the wrong "referenced" Synapse log config. `docs/stack-e-integracoes.md` lists Hermes `v0.23.3` (compose runs `v0.23.6`) and DuckDNS as the public hostname pattern (the primary zone is now `mywire`); `docs/arquitetura.md`, `docs/convencoes-e-testes.md` and `docs/estrutura.md` cite `home/.chezmoitemplates/common/caddyfile_hermes.tmpl`, but the file is `caddyfile_hermes`. `.planning/STATE.md` says Phase 2 is "Ready to plan / Plan: Not started" with "Current focus: Phase 01" and a resolved Phase 1 blocker, although decision D-09 (Caddy sends `/v1/*` and `/mcp/*` to `hindsight:8888`) was committed outside the GSD flow in 12bdda1 and is live. NET-06 is "Pending" while its routing half is done.
- Files: `docs/pontos-de-atencao.md`, `docs/stack-e-integracoes.md`, `docs/arquitetura.md`, `docs/convencoes-e-testes.md`, `docs/estrutura.md`, `.planning/STATE.md`, `.planning/REQUIREMENTS.md`, `.planning/phases/02-rede-da-vps-com-caddy-e-tailscale/02-CONTEXT.md`
- Impact: planners re-plan fixed work or plan against stale code. The code-insights section of `02-CONTEXT.md` says every `hindsight.*` name goes to `hindsight:9999`, which is no longer true, and many unplanned commits since then changed Phase 2/4 files (OmniRoute heap and URLs, Synapse `server_name`, Hindsight hostnames, Hermes image, the new `home/dot_devin/mcp_config.json.tmpl`, the Itau git include).
- Fix approach: when planning Phase 2, read the current `Caddyfile.tmpl` and compose files instead of the `02-CONTEXT.md` snapshot; record D-09 as done in the Phase 2 plan and in `.planning/STATE.md`; mark the Phase 1 items as fixed in `docs/pontos-de-atencao.md` and fix the stale references.
- Covered by: not covered (do it as the first step of Phase 2 planning).

**Floating versions and unpinned installers (Medium):**
- Issue: reproducibility depends on whatever upstream publishes at apply or pull time.
  - `latest` or untagged: `home/dot_local/opt/stacks/ollama/compose.yaml.tmpl:3` (`ollama/ollama:latest`); `home/.chezmoidata/ollama.yaml:3` (`version: "latest"`) plus `curl -fsSL https://ollama.com/install.sh | sh` in root mode (`home/.chezmoiscripts/linux/run_once_after_504-install-ollama.sh.tmpl:82`); `home/dot_local/opt/stacks/caddy/compose.yaml.tmpl:33` (`caddy:alpine`); `home/private_dot_config/mise/config.toml.tmpl:1-15` (node, java, go, python, uv and npm tools on `latest`); `home/dot_local/opt/stacks/openknowledge/Dockerfile` (`npm install -g @inkeep/open-knowledge` without a version, on `node:24-slim`).
  - Floating major/minor tags that REL-02 does not name: `louislam/dockge:1` (`home/dot_local/opt/dockge/compose.yaml.tmpl:3`), `louislam/uptime-kuma:2` (`home/dot_local/opt/stacks/uptime-kuma/compose.yaml.tmpl:3`), `pgvector/pgvector:pg18` (`home/dot_local/opt/stacks/postgres/compose.yaml.tmpl:4`), `qdrant/qdrant:v1.20` (`home/dot_local/opt/stacks/qdrant/compose.yaml.tmpl:3`).
  - Installers outside REL-02: `home/.chezmoidata/ai_tools.yaml` (11 global npm packages, most `@latest` or untagged, and 10 `curl | sh` installers, one fetched from a branch head on `raw.githubusercontent.com`); `home/.chezmoiscripts/vps/run_once_after_531-install-agentmemory.sh.tmpl:24`; `home/.chezmoiscripts/vps/run_once_after_532-install-camofox.sh.tmpl:34` (`camofox-browser@latest`); `home/.chezmoiscripts/unix/run_once_after_556-configure-tailscale.sh.tmpl` (`tailscale.com/install.sh`); externals that track `main`/`master` (`home/.chezmoiexternals/atuin.toml.tmpl`, `git.toml.tmpl`, `i3.toml.tmpl`, `tmux.toml.tmpl`).
- Files: as listed.
- Impact: a rebuild or a new machine gets different versions; breakage arrives silently; rollback needs archaeology. Lazygit, atuin, glab and Ollama tarballs have no checksum check (accepted risk R-01-10 in `.planning/phases/01-apply-em-todo-perfil-e-ci/01-SECURITY.md` until REL-02).
- Fix approach: pin explicit versions (digests for images) and keep them in `home/.chezmoidata/` so `ci/render.sh` sees them; schedule upgrades (Renovate on Forgejo or a monthly review); install CLIs through `mise` with exact versions. Pinning the Ollama version is safe: `ci/check-regressions.sh` (B7) asserts that a pinned version renders on macOS.
- Covered by: REL-02 (Phase 4) for `ollama/ollama`, native Ollama, `caddy`, the mise tools and the OpenKnowledge Dockerfile only; the rest is not covered.

**Hardcoded domains, VPS IP and home-directory paths (Medium):**
- Issue: the primary DDNS domain and aliases under other DDNS zones are literals in every site block of `home/dot_local/opt/stacks/caddy/Caddyfile.tmpl`, in `home/dot_local/opt/stacks/omniroute/compose.yaml.tmpl:27-31`, `home/dot_local/opt/stacks/synapse/compose.yaml.tmpl:7`, `home/dot_local/opt/stacks/synapse/data/homeserver.yaml.tmpl:20-21,49,64`, `home/dot_local/opt/stacks/openknowledge/compose.yaml.tmpl:17`, `home/dot_hindsight/coding-agent.json.tmpl:4`, `home/.chezmoidata/termux/data.yaml:28` and `home/private_dot_ssh/private_known_hosts.tmpl`. The public VPS IP is a literal in the four OmniRoute clients (`home/dot_claude/settings.json.tmpl:7`, `home/dot_codex/private_config.toml.tmpl:13`, `home/private_dot_config/opencode/opencode.json.tmpl:19`, `home/dot_zshrc.d/604-openclaude.zsh.tmpl:116`), in `LIVE_WS_ALLOWED_HOSTS` (`home/dot_local/opt/stacks/omniroute/compose.yaml.tmpl:27`) and in `home/private_dot_ssh/private_known_hosts.tmpl`. Fixed home paths: `/home/ubuntu` in `home/dot_local/opt/stacks/uptime-kuma/compose.yaml.tmpl:7` and in the read-only `~/.hermes` mount at `home/dot_local/opt/dockge/compose.yaml.tmpl:24`; a personal machine's home in the non-template files `home/private_dot_config/greenclip.toml:2` and `home/private_dot_config/networkmanager_dmenu/empty_config.ini:2`. Agent configs with a work machine's home are under Known Bugs.
- Files: as listed.
- Impact: changing domain or VPS needs a multi-file search and replace; the repo can't be reused. Synapse's `server_name` must keep the primary domain (changing it breaks Matrix identities, per `02-CONTEXT.md`). Taking the IP out of templates doesn't take it out of git history or `.planning/phases/02-rede-da-vps-com-caddy-e-tailscale/02-CONTEXT.md`, so HYG-01 is a maintainability fix, not a confidentiality fix.
- Fix approach: variables such as `vps.domain`, `vps.aliases` and `vps.host` in `home/.chezmoidata/vps/`, mirrored in `ci/profiles/*.yaml`; render Caddy site addresses with `range`; derive every host path from `{{ .chezmoi.homeDir }}`; turn `greenclip.toml` and `empty_config.ini` into templates.
- Covered by: HYG-01 (Phase 2) for domains and IP; REL-01 (Phase 2) for the Uptime Kuma path; the Dockge mount and the other home paths are not covered.

**Duplicate and leftover install paths for services that run in Docker (Medium):**
- Issue: host-level installers and units duplicate Docker stacks or point at units that don't exist.
  - `home/.chezmoiscripts/vps/run_once_after_530-install-caddy.sh.tmpl` installs Caddy from apt on the host (see Known Bugs).
  - `home/.chezmoiscripts/vps/run_once_after_531-install-agentmemory.sh.tmpl:24-27` and `home/.chezmoiscripts/vps/run_once_after_532-install-camofox.sh.tmpl:34-37` install npm packages and run `systemctl --user enable --now <unit> || true` for `agentmemory.service` and `camofox.service`, neither of which is in the repo, so the enable fails silently; Camofox already runs as `home/dot_local/opt/stacks/camofox/`.
  - `home/private_dot_config/private_systemd/private_user/omniroute.service.tmpl` (source build in `~/.local/src/OmniRoute`, matching the unused `method: "source"` in `home/.chezmoidata/omniroute.yaml`) and `home/private_dot_config/private_systemd/private_user/hermes-dashboard.service.tmpl` (native dashboard on all interfaces, port 9119, the host port Caddy publishes for the Dockerized dashboard) are deployed to every Linux profile.
  - `home/dot_zshrc.d/606-hermes.zsh.tmpl:7-11` manages a `hermes-gateway.service` system unit the repo doesn't define; the `vps-logs` alias in `home/dot_zshrc.d/termux.zsh.tmpl` tails `journalctl -u omniroute`, but OmniRoute runs in Docker.
  - Dead files: `home/.chezmoitemplates/common/caddyfile_hermes` (never included; reads the nonexistent `.features.ai.hermes.*`), `home/.chezmoiexternals/firefox.toml.tmpl` and `home/.chezmoiexternals/icons.toml.tmpl` (no entries), `home/private_dot_coderabbit/encrypted_private_auth.json.asc` (its installer was removed in Phase 1; the file is still deployed except on omarchy and Itau).
- Files: as listed.
- Impact: two runtimes per service invite port conflicts (80, 9119, 9377) and confusion about which process is live; dead files cost review time and keep a credential on disk for a tool that isn't installed.
- Fix approach: make Docker the only runtime on the VPS; delete the unused units, scripts and aliases, or gate them behind flags that default to off; the user decides on the coderabbit `encrypted_*` file.
- Covered by: not covered (REL-03 covers only the OmniRoute Dockerfile and version source; HYG-08 only the Synapse log config and `hyprland.conf.save`).

**Debug log levels in production (Medium):**
- Issue: `APP_LOG_LEVEL=debug` (`home/dot_local/opt/stacks/omniroute/compose.yaml.tmpl:15`), `HINDSIGHT_API_LOG_LEVEL: debug` (`home/dot_local/opt/stacks/hindsight/compose.yaml.tmpl:19`), `QDRANT__LOG_LEVEL=DEBUG` (`home/dot_local/opt/stacks/qdrant/compose.yaml.tmpl:18`) and `"logLevel": "debug"` in the Hindsight client (`home/dot_hindsight/coding-agent.json.tmpl:43`).
- Files: as listed.
- Impact: request details, prompts and memory content end up in container logs, which are not rotated (see Performance Bottlenecks).
- Fix approach: `info` by default, debug only while investigating.
- Covered by: HYG-04 (Phase 4) covers only OmniRoute.

**OmniRoute has four version references (Low-Medium):**
- Issue: compose runs `ghcr.io/cheaper-inference/omniroute:3.8.54-web-bun` (`home/dot_local/opt/stacks/omniroute/compose.yaml.tmpl:3`); `home/dot_local/opt/stacks/omniroute/Dockerfile:1` builds from `diegosouzapw/omniroute:3.8.49-web`, but no `build:` uses it; `home/.chezmoidata/omniroute.yaml:7` declares `3.8.46` and nothing reads it; the commented `chatgpt-web-codex-browser` service (`compose.yaml.tmpl:94-119`, plus `:9-11` and `:90`) builds from `release/v3.8.51` of the previous upstream.
- Files: as listed.
- Impact: no one knows which version is official; the publisher change from `diegosouzapw` to `cheaper-inference` goes unnoticed.
- Fix approach: one version key in `home/.chezmoidata/omniroute.yaml`, read by the compose image tag; delete the Dockerfile and the commented block, or record why it is disabled.
- Covered by: REL-03 and HYG-03 (Phase 4).

**Synapse files duplicated after the domain change (Low):**
- Issue: `home/dot_local/opt/stacks/synapse/data/` holds three byte-identical log configs. Only `matrix.fabiosouzadev.mywire.org.log.config.tmpl` is referenced (`homeserver.yaml.tmpl:49`); `matrix-fabiosouzadev.duckdns.org.log.config.tmpl` and `matrixfabiosouzadev.duckdns.org.log.config.tmpl` are orphans. Of the three signing keys, only `encrypted_matrix.fabiosouzadev.mywire.org.signing.key.asc` is referenced (`homeserver.yaml.tmpl:64`); the two DuckDNS keys are still deployed. The editor backup `home/private_dot_config/hypr/hyprland.conf.save` also remains.
- Files: as listed.
- Impact: maintenance confusion; stale signing keys written to disk.
- Fix approach: delete the orphan log configs and `hyprland.conf.save`; the user deletes the two orphan `encrypted_*signing.key.asc` files.
- Covered by: HYG-08 (Phase 4). Its wording, and B9 in `docs/pontos-de-atencao.md`, predate the third copy and name the wrong file as the referenced one; update the requirement text.

**`.gitattibutes` is misspelled, and its rules would break shell scripts (Low-Medium):**
- Issue: the root file is named `.gitattibutes`, so git ignores it (`git check-attr -a` reports nothing). If it is renamed as-is, `*.sh text eol=crlf` checks out `ci/*.sh`, `home/dot_local/opt/stacks/openknowledge/entrypoint.sh`, `home/dot_local/opt/stacks/postgres/init-databases.sh` and `home/dot_screenlayout/executable_i3_detect_displays.sh` with CRLF, which breaks bash on Linux and the OpenKnowledge container entrypoint.
- Files: `.gitattibutes`
- Impact: line endings depend on each clone's `core.autocrlf` (the Windows dev machine sets `true` system-wide); the index is LF except the two Firefox `user.js.tmpl` files under `home/private_dot_mozilla/`; `ci/render.sh` strips CR defensively.
- Fix approach: rename to `.gitattributes` with `* text=auto eol=lf`, `*.sh text eol=lf`, `*.tmpl text eol=lf`, `*.ps1 text eol=crlf`, then `git add --renormalize .`.
- Covered by: not covered.

**Ignore lines that do nothing, and VPS flags that apply everywhere (Low):**
- Issue: `home/.chezmoiignore.tmpl` lists `.chezmoidata/linux/**`, `.chezmoidata/windows/**`, `.chezmoidata/darwin/**`, `.chezmoidata/termux/**` and `.chezmoiexternals/linux/**`. Ignore patterns match target paths, and chezmoi loads all of `home/.chezmoidata/` before it evaluates the ignore file, so these lines are no-ops (`docs/convencoes-e-testes.md` section 4 already says data is global). As a result `home/.chezmoidata/vps/features.yaml` (`features.dockge`, `features.tailscale`, `features.hermes.*`) is active on every profile. The omarchy block ignores `.config/dusnt/**` (typo for `dunst`, `home/.chezmoiignore.tmpl:102`).
- Files: `home/.chezmoiignore.tmpl`, `home/.chezmoidata/vps/features.yaml`
- Impact: misleading structure; a flag added to `vps/features.yaml` with VPS-only intent reaches laptops (Composio installs on personal machines because of it).
- Fix approach: delete the no-op lines; compute profile-specific flags in the `$features` dict of `home/.chezmoi.yaml.tmpl`, or gate the consumers with `.settings.vps`.
- Covered by: not covered.

**`ARENA_ELO_SYNC` disabled with a stale comment (Low):**
- Issue: `ARENA_ELO_SYNC_ENABLED=false #Erro nesta versão` (`home/dot_local/opt/stacks/omniroute/compose.yaml.tmpl:61`) was written for an older image; the stack runs `3.8.54-web-bun`.
- Files: `home/dot_local/opt/stacks/omniroute/compose.yaml.tmpl`
- Impact: a feature may be off for no reason.
- Fix approach: test it on the current image and record version and result in the comment.
- Covered by: HYG-02 (Phase 4).

## Known Bugs

**Host Caddy from apt competes with the Dockerized Caddy for port 80 (Medium-High):**
- Symptoms: on a freshly provisioned VPS the `caddy` stack fails to start because port 80 is taken: the apt package starts its own `caddy.service` with a default site on port 80.
- Files: `home/.chezmoiscripts/vps/run_once_after_530-install-caddy.sh.tmpl:13-23`, `home/dot_local/opt/stacks/caddy/compose.yaml.tmpl:37-40`
- Trigger: `chezmoi apply` on a new or rebuilt VPS (a migration, or a rebuild after data loss), then starting the `caddy` stack.
- Workaround: `sudo systemctl disable --now caddy` on the host before starting the stack.
- Fix approach: remove the apt install and keep only the `ufw` lines (`:25-32`), or disable the host service in the script. Covered by: not covered.

**Caddy and Uptime Kuma both publish host port 3001 (Medium):**
- Symptoms: whichever stack starts second fails with "port is already allocated"; start order decides which one works.
- Files: `home/dot_local/opt/stacks/caddy/compose.yaml.tmpl:41`, `home/dot_local/opt/stacks/uptime-kuma/compose.yaml.tmpl:9-10`
- Trigger: starting both stacks, e.g. after a reboot.
- Workaround: none in code.
- Fix approach: drop the `ports` of Uptime Kuma (it is already on `edge-network` behind Caddy). Covered by: REL-01 (Phase 2).

**Agent configs point at one machine's home directory (Medium):**
- Symptoms: on every machine but the one they were captured from, the GSD and Hindsight hooks and MCP servers fail at session start or tool use; the tool installers rewrite the paths locally and the next `chezmoi apply` reverts them.
- Files: `home/dot_claude/settings.json.tmpl` (22 lines with a fixed `/home/<user>` path in `hooks`), `home/dot_qwen/settings.json.tmpl` (18), `home/dot_codex/private_config.toml.tmpl` (12: the Hindsight MCP server path, `[hooks.state."…"]` trusted hashes and a `[projects."…"]` trust entry, which are Codex runtime state), `home/private_dot_config/opencode/opencode.json.tmpl:11` (Hindsight plugin path), `home/dot_devin/mcp_config.json.tmpl:7` (a Windows user-profile path to a global npm module).
- Trigger: `chezmoi apply` on personal Linux, macOS, the VPS or Termux.
- Workaround: none; hooks error out.
- Fix approach: build paths from `{{ .chezmoi.homeDir }}` (with `replace "\\" "/"` on Windows); drop `[hooks.state]` and `[projects]` from the template; consider `modify_` templates so installer-managed keys stay local. Covered by: not covered.

**`hindsight-coding-agent` entry installs extra npm packages (Medium):**
- Symptoms: the rendered installer runs `npm install -g @vectorize-io/hindsight-coding-agents install all`. npm treats `install` and `all` as package names and installs them globally from the public registry, or fails and aborts the rest of the script (`set -euo pipefail` from `home/.chezmoitemplates/common/script_helper`).
- Files: `home/.chezmoidata/ai_tools.yaml:45-47`, `home/.chezmoiscripts/unix/run_once_after_590-install-ai-tools.sh.tmpl:25`
- Trigger: any non-VPS profile with `features.ai.harness_tools: true` (the default in `ai_tools.yaml`); confirmed with `bash ci/render.sh one linux-arch home/.chezmoiscripts/unix/run_once_after_590-install-ai-tools.sh.tmpl`.
- Workaround: none.
- Fix approach: split the package from the post-install command (e.g. a `post_install` field rendered as `npx -y @vectorize-io/hindsight-coding-agents install all`), pin a version, and add a regression check that every npm line carries exactly one package spec. Covered by: not covered.

**Hindsight project bank has no git seed after the route fix (Medium):**
- Symptoms: `hindsight_sync_status` for `coding-agent::chezmoi` reports `gitlogPresent: false` on 2026-12-04, two days after D-09 went live, and the bank has no knowledge pages, so recall returns nothing project-specific.
- Files: `home/dot_hindsight/coding-agent.json.tmpl:30-36` (`autoSeed`, `seedLimit`, `codebaseSurvey`), `home/dot_local/opt/stacks/caddy/Caddyfile.tmpl:58-72`
- Trigger: sessions in this repo since 12bdda1.
- Workaround: treat Hindsight as empty for this project and follow `AGENTS.md` (check `gitlogPresent: true` before relying on `hindsight_ingest_document` or `hindsight_capture_initiative`).
- Fix approach: look for plugin-local seed or survey markers under `~/.hindsight/` written while every `/v1` call returned 404 (the plugin treated 404 as "empty"), clear them, run a session and re-check `hindsight_sync_status`; then ingest the phase `*-CONTEXT.md` files as `AGENTS.md` asks. Covered by: D-10 in `.planning/phases/02-rede-da-vps-com-caddy-e-tailscale/02-CONTEXT.md` (NET-06, Phase 2).

**Composio is installed where it isn't on PATH, and on PATH where it isn't installed (Low-Medium):**
- Symptoms: on non-VPS profiles Composio lands in `~/.composio` but is never added to PATH; on the VPS the PATH entry exists but nothing installs Composio.
- Files: `home/.chezmoiscripts/unix/run_once_after_590-install-ai-tools.sh.tmpl:6,41,58` (installs only when `not .settings.vps`, inside a `script_is_not_vps` script), `home/dot_zshrc.d/312-source-composio.zsh.tmpl:1` (PATH only when `.settings.vps`), flags in `home/.chezmoidata/vps/features.yaml:14-15`
- Trigger: `features.hermes.composio.enabled: true` (the default).
- Workaround: call `~/.composio/composio` by path.
- Fix approach: decide where Composio belongs (Hermes on the VPS is its consumer) and make both conditions agree; extend `c_m2_composio` in `ci/check-regressions.sh` to assert the pair. Covered by: not covered (recorded in `.planning/phases/01-apply-em-todo-perfil-e-ci/01-03-SUMMARY.md`).

**`github_latest_tag` reports success when the GitHub API call fails (Low):**
- Symptoms: on rate limit or network error the helper prints an error and returns 0 with empty output; callers continue with an empty tag and fail later at a download with a malformed URL.
- Files: `home/.chezmoitemplates/common/script_release_helpers:157-160` (`return 0`); callers `home/.chezmoiscripts/linux/run_once_after_504-install-ollama.sh.tmpl:23`, `home/.chezmoiscripts/darwin/run_once_after_504-install-ollama-darwin.sh.tmpl:13`, `home/.chezmoiscripts/unix/run_once_after_529-install-lazygit.sh.tmpl:38`, `home/.chezmoiscripts/unix/run_once_after_536-install-atuin.sh.tmpl:37`; test `ci/test-release-helpers.sh:164-171` (case 4 wraps the call in `|| true` and never checks the status). `gitlab_latest_tag` returns 1 correctly (`script_release_helpers:198-201`).
- Trigger: the unauthenticated GitHub API limit (60 requests per hour) during a fresh apply.
- Workaround: export `GITHUB_TOKEN` before `chezmoi apply`.
- Fix approach: `return 1`, and assert a non-zero status in case 4. Covered by: REL-04 (Phase 1, complete); this is a residual defect.

**Termux SSH helper looks for the key under its source-state name (Low):**
- Symptoms: `run_once_after_100-termux-ssh-setup` always reports the key as missing and exits 0. It also tells the user to run `ssh vps` (aliased in `termux.zsh.tmpl`), but the repo manages no SSH config with a `vps` host.
- Files: `home/.chezmoiscripts/termux/run_once_after_100-termux-ssh-setup.sh.tmpl:11`, `home/.chezmoidata/termux/data.yaml:30`, `home/private_dot_ssh/encrypted_private_readonly_ssh-key-oracle-dev-2.key.asc` (target `~/.ssh/ssh-key-oracle-dev-2.key`, confirmed with `chezmoi target-path`), `home/dot_zshrc.d/termux.zsh.tmpl`
- Trigger: `chezmoi apply` on Termux.
- Workaround: `ssh -i ~/.ssh/ssh-key-oracle-dev-2.key <user>@<host>`.
- Fix approach: use the target name in the data and the script; manage `~/.ssh/config` with a `Host vps` block built from `.termux.ssh.*`. Covered by: not covered.

**`hermes-sync-push` alias is cut short by nested quotes (Low):**
- Symptoms: the alias body ends at `git commit -m backup:` (no push), and the leftover words reach `alias` as separate names at every shell start (bash reproduces it as `alias: update: not found`).
- Files: `home/dot_zshrc.d/606-hermes.zsh.tmpl:27`
- Trigger: any shell that sources `~/.zshrc.d/606-hermes.zsh`.
- Workaround: run the steps by hand.
- Fix approach: single-quote the alias body or make it a function, and stage explicit paths instead of `git add .` (see Fragile Areas). Covered by: not covered.

## Security Considerations

**Plaintext registry credential committed to the public repository (High):**
- Risk: `home/dot_m2/settings.xml.tmpl:12` holds a literal `<password>` (an AWS CodeArtifact authorization token) for a client's Maven registry, next to the account-specific registry URL. It came in with 7a255db; the file has no template logic and is deployed to every profile except omarchy and Itau, and its `<mirrorOf>*</mirrorOf>` (`:41`) routes every Maven request on those machines to that registry. CodeArtifact tokens expire after at most 12 hours, so the committed value is probably dead, but it stays in public history, and keeping the token in the template makes every refresh another plaintext commit.
- Files: `home/dot_m2/settings.xml.tmpl`
- Current mitigation: token lifetime only.
- Recommendations: read the token from the environment (`${env.CODEARTIFACT_AUTH_TOKEN}` in `settings.xml`, exported by a shell helper that calls `aws codeartifact get-authorization-token`) or from a new `encrypted_*` file via `include | decrypt` (user step); gate `.m2/**` to the Zup profile; confirm with the token owner that it is expired or revoked; add secret scanning to CI (see Missing Critical Features).
- Covered by: not covered.

**Encrypted targets are not scoped per profile (High):**
- Risk: decrypted secrets land on machines that don't need them.
  - Every non-VPS profile receives the VPS stacks. `.local/**` is ignored only in the omarchy and Itau blocks (`home/.chezmoiignore.tmpl:126,177`); `bash ci/render.sh gate --list --only dot_local/opt linux-arch macos` renders all 14 compose files, the Caddyfile and `home/dot_local/opt/stacks/synapse/data/homeserver.yaml.tmpl` for laptops. `chezmoi apply` on personal and Zup machines therefore writes the 7 decrypted stack `.env` files (`home/dot_local/opt/stacks/*/encrypted_dot_env.asc`), the Synapse secrets and signing keys and the OmniRoute config dump (`home/dot_local/opt/stacks/omniroute/restore/encrypted_private_config.sql.asc`) under `~/.local/opt/`.
  - No profile ignores `.hermes/**` (Hermes `.env`, Google token, Matrix recovery key, a CV PDF), `.camofox/**` (LinkedIn session cookie), `.keys/**` (five API keys as plain files) or `.ssh/**` (personal, VPS, Oracle and other employers' private keys). The Zup profile has no ignore block at all; the Itau block (`home/.chezmoiignore.tmpl:138-186`) skips `.aws`, `.local`, `.zshrc.d` and more, but not those four.
  - Applying on an employer-managed machine requires the single GPG key on it and leaves these plaintext files under the employer's endpoint management and backups.
- Files: `home/.chezmoiignore.tmpl`, `home/dot_local/opt/`, `home/dot_hermes/`, `home/dot_camofox/`, `home/dot_keys/`, `home/private_dot_ssh/`
- Current mitigation: none beyond encryption at rest in git.
- Recommendations: ignore `.local/opt/**`, `.hermes/**` and `.camofox/**` in the `{{ if not .settings.vps }}` block (unless Hermes is meant to run on that machine); on `.settings.ismanaged`, ignore every personal secret target and re-allow only what that workplace needs (e.g. the Zup SSH key, `.devin/**` on Itau); add a CI check that lists the managed encrypted targets per fixture (names only, no decryption) and fails on unexpected ones; add Itau and Windows fixtures to `ci/profiles/`.
- Covered by: not covered (SEC-03 covers only the GPG key backup).

**TLS verification disabled in work-profile configs (High on the affected machine):**
- Risk: `home/private_dot_config/git/config.itau.inc.tmpl:10-11` sets `[http] sslVerify = false` for every host, included on the Itau profile by `home/private_dot_config/git/config.tmpl:57-59`. Every HTTPS git operation there accepts any certificate, so a network-level attacker could tamper with fetched repositories, including this one from Codeberg, whose templates `chezmoi apply` then evaluates on that machine. `home/dot_devin/mcp_config.json.tmpl:13,26-27` sets `NODE_TLS_REJECT_UNAUTHORIZED=0` and `npm_config_strict_ssl=false` for MCP servers started with `npx -y`, so code is downloaded and executed without certificate checks; no profile ignores `.devin/**`, so this file lands everywhere.
- Files: `home/private_dot_config/git/config.itau.inc.tmpl`, `home/private_dot_config/git/config.tmpl`, `home/dot_devin/mcp_config.json.tmpl`
- Current mitigation: none.
- Recommendations: trust the corporate root CA instead (`http.sslCAInfo`, `NODE_EXTRA_CA_CERTS`, `npm_config_cafile`); if one internal host must be exempt, scope the setting with `[http "https://<host>/"]`; gate `.devin/**` to the Itau profile.
- Covered by: not covered.

**Administrative and plain-HTTP ports published on all VPS interfaces (High):**
- Risk: `home/dot_local/opt/stacks/caddy/compose.yaml.tmpl:41-51` publishes 11 ports besides 80/443, and `home/dot_local/opt/stacks/caddy/Caddyfile.tmpl` serves each through an `http://:<port>` site address; `http://:20132` (OmniRoute Live WS) has no HTTPS hostname at all (`:88-96`). The Hindsight block shares `http://:9999` with its hostnames, so the D-09 routes (`/v1/*`, `/mcp/*` → `hindsight:8888`) are also served in plain HTTP on 9999, next to the dashboard (`:58-72`). Camofox publishes its API, noVNC and raw VNC directly, with `VNC_BIND` on all interfaces (`home/dot_local/opt/stacks/camofox/compose.yaml.tmpl:6,37`); Dockge publishes 5001 (`home/dot_local/opt/dockge/compose.yaml.tmpl:6-8`). Docker-published ports bypass `ufw`, so the Oracle security list, which isn't versioned, is the only barrier. Anything sent to these ports (headers, tokens, prompts, memories) travels unencrypted.
- Files: as listed.
- Current mitigation: Oracle security list (manual, unversioned); `ufw` allows only 80/443 for host processes (`home/.chezmoiscripts/vps/run_once_after_530-install-caddy.sh.tmpl:25-32`).
- Recommendations: apply Phase 2 decisions D-01..D-08: drop the `http://:<port>` addresses and the extra `ports`; serve admin panels on the tailnet `*.ts.net` name bound to the Tailscale IP (D-05; the Caddy container needs access to `tailscaled`, an open point in `.planning/STATE.md`); keep the Camofox API Docker-only (D-03); serve noVNC through Caddy on the tailnet and publish no raw VNC (D-08); keep `/v1/*` and `/mcp/*` on the public Hindsight hostname when its dashboard moves (D-04, D-09).
- Covered by: NET-01..NET-04 and SEC-01 (Phase 2).

**OmniRoute clients send the API key over plain HTTP (High):**
- Risk: the four clients call the OmniRoute API by the public IP on port 20129 over `http://` (`home/dot_claude/settings.json.tmpl:7`, `home/dot_codex/private_config.toml.tmpl:13`, `home/private_dot_config/opencode/opencode.json.tmpl:19`, `home/dot_zshrc.d/604-openclaude.zsh.tmpl:116`), so the key and every prompt cross the internet unencrypted.
- Files: as listed.
- Current mitigation: none; an HTTPS site already exists (`omniroute-api.*` in `home/dot_local/opt/stacks/caddy/Caddyfile.tmpl:79-86`).
- Recommendations: point the clients at the HTTPS hostname through the HYG-01 variables, then close 20129.
- Covered by: NET-05 (after HYG-01), Phase 2.

**`docker.sock` mounted in panels reachable from the network (High):**
- Risk: control of the Docker socket amounts to root on the host. Dockge mounts it with `DOCKGE_ENABLE_CONSOLE=true` and publishes 5001 (`home/dot_local/opt/dockge/compose.yaml.tmpl:6-10,28`); Uptime Kuma mounts it read-write and publishes 3001 (`home/dot_local/opt/stacks/uptime-kuma/compose.yaml.tmpl:8-10`).
- Files: as listed.
- Current mitigation: Oracle security list only.
- Recommendations: D-06 (read-only socket proxy with a pinned image for Uptime Kuma) and D-07 (Dockge only on the tailnet).
- Covered by: SEC-01 and NET-03 (Phase 2).

**Decrypted secrets written to files without `private_` (Medium):**
- Risk: targets without the `private_` attribute are created with the default umask, typically world-readable: `home/dot_keys/encrypted_*.txt.asc` (to `~/.keys/`), `home/dot_zshrc.d/encrypted_{300,403,404,405}-*.zsh.asc`, the stack `encrypted_dot_env.asc` files, `home/dot_local/opt/stacks/synapse/encrypted_*-key.txt.asc`, `home/dot_local/opt/stacks/synapse/data/encrypted_*signing.key.asc` and `home/dot_camofox/cookies/encrypted_linkedin.txt.asc`; plus templates that inline decrypted values: `home/dot_claude/settings.json.tmpl:8`, `home/dot_codex/auth.json.tmpl:6`, `home/dot_hindsight/coding-agent.json.tmpl:5`, `home/dot_devin/mcp_config.json.tmpl:38`, `home/dot_zshrc.d/604-openclaude.zsh.tmpl:117`, `home/dot_zshrc.d/605-omniroute.zsh.tmpl:7` and `home/dot_local/opt/stacks/synapse/data/homeserver.yaml.tmpl:41,59,62,63`. The `~/.keys/*` files and the four Synapse `*-key.txt` files exist only to feed `include`, yet chezmoi also deploys them as targets.
- Files: as listed.
- Current mitigation: home-directory permissions, which are not guaranteed on every host, inside containers that mount these paths, or in backups.
- Recommendations: rename to `encrypted_private_*` / `private_*` (renaming encrypted files is a user step); add `.keys/**` and the include-only Synapse files to `home/.chezmoiignore.tmpl` (`include` reads the source path, so templates keep working); before making Synapse files private, run the container with the host `UID`/`GID` (the image defaults to UID 991).
- Covered by: not covered.

**One GPG key protects everything, and every ciphertext revision is public (Medium):**
- Risk: the 44 `encrypted_*.asc` files use `encryption: gpg` with a single recipient (`home/.chezmoi.yaml.tmpl:290-295`); recovery isn't documented beyond the reminder in `README.md:206`. Losing the key loses every secret. A compromised key exposes every secret ever committed, because old ciphertexts stay in public history: a "rotation" made by committing a new ciphertext (13 commits to `home/dot_hermes/encrypted_private_dot_env.asc` since 8f1351c; `hermes-sync` and `omniroute-sync` re-encrypt live state into the repo) doesn't protect values that weren't revoked at the provider.
- Files: `home/.chezmoi.yaml.tmpl`, `README.md`, every `encrypted_*.asc`
- Current mitigation: the private key is kept outside the repo.
- Recommendations: SEC-03 procedure (offline backup, import before the first apply); rotate by revoking at the provider and then committing the new ciphertext; use an encryption subkey with an expiry date; keep the key off employer-managed machines (see the scoping item above).
- Covered by: SEC-03 (Phase 3) for backup and recovery; compromise handling and rotation practice are not covered.

**OmniRoute dashboard can reveal stored provider keys (Medium):**
- Risk: `ALLOW_API_KEY_REVEAL=true` (`home/dot_local/opt/stacks/omniroute/compose.yaml.tmpl:36`) while the dashboard is also served in plain HTTP on 20128 (`home/dot_local/opt/stacks/caddy/Caddyfile.tmpl:74-77`); a hijacked dashboard session exposes every upstream provider key.
- Files: as listed.
- Current mitigation: none specific.
- Recommendations: `ALLOW_API_KEY_REVEAL=false`; dashboard only on the tailnet (D-04).
- Covered by: SEC-02 (Phase 2).

**Hermes agent and OpenKnowledge hold high-value capabilities behind public hostnames (Medium):**
- Risk: the Hermes container (`home/dot_local/opt/stacks/hermes/compose.yaml.tmpl`) runs a local terminal backend (`home/dot_hermes/config.yaml.tmpl:438-439`), reads and sends mail with an app password (`home/dot_hermes/home/dot_config/himalaya/config.toml.tmpl`), mounts the LinkedIn session cookies (`compose.yaml.tmpl:16`) and mounts `~/.hermes` read-write with the Google token and Matrix recovery key; its gateway API is published on a public hostname and on plain-HTTP 8642 (`Caddyfile.tmpl:42-50`). Untrusted inbound content (email, Matrix messages, web pages) reaches an agent that can run commands and send mail. OpenKnowledge runs with `OK_ALLOW_EXTERNAL: "1"` on a public hostname plus `http://:8085` (`home/dot_local/opt/stacks/openknowledge/compose.yaml.tmpl:16-17`, `Caddyfile.tmpl:37-40`) and holds a Codeberg deploy key for the knowledge repository.
- Files: as listed.
- Current mitigation: CPU and memory limits on Hermes (`compose.yaml.tmpl:28-32`).
- Recommendations: settle both exposures under Phase 2 D-02; restrict toolsets per messaging platform (`platform_toolsets`, `home/dot_hermes/config.yaml.tmpl:1537`); give Hermes a read-only mail credential if sending isn't needed; keep secrets the agent doesn't use out of `~/.hermes`.
- Covered by: D-02 (Phase 2) for exposure only.

**Synapse URL-preview blocklist is incomplete (Medium):**
- Risk: `url_preview_enabled: true` with a blocklist of only loopback and the RFC 1918 private ranges (`home/dot_local/opt/stacks/synapse/data/homeserver.yaml.tmpl:69-74`). Synapse's documented recommended list also covers link-local (where cloud instance metadata lives), carrier-grade NAT (the range Tailscale assigns) and IPv6 loopback, link-local and unique-local, among others. Once Phase 2 binds admin panels to the Tailscale IP, preview fetches made from the VPS could reach them.
- Files: `home/dot_local/opt/stacks/synapse/data/homeserver.yaml.tmpl`
- Current mitigation: partial blocklist.
- Recommendations: copy the full recommended list from the Synapse configuration documentation, or disable URL previews.
- Covered by: not covered.

**Installer supply chain and auto-updating agent tooling (Medium):**
- Risk: `home/.chezmoiscripts/unix/run_once_after_590-install-ai-tools.sh.tmpl:47` pipes 10 remote scripts into shells (one from a branch head) and installs 11 global npm packages, mostly `@latest` (`home/.chezmoidata/ai_tools.yaml`); the Hindsight client and opencode update themselves (`home/dot_hindsight/coding-agent.json.tmpl:42`, `home/private_dot_config/opencode/opencode.json.tmpl:7`). These tools run as the user, next to the decrypted secrets above. Only the Composio line is an accepted risk (R-01-11 in `.planning/phases/01-apply-em-todo-perfil-e-ci/01-SECURITY.md`).
- Files: as listed.
- Current mitigation: HTTPS sources; `run_once_` limits re-execution to content changes.
- Recommendations: pin versions, drop tools no longer used, prefer package managers with checksums or signatures, and disable auto-update for pinned tools.
- Covered by: not covered (REL-02 leaves out the AI tools).

**mise trusts configs in third-party checkouts (Low-Medium):**
- Risk: `home/private_dot_config/mise/config.toml.tmpl:19,24-27` enables `experimental = true` and trusts `~/Workspaces/Others`, where `home/.chezmoiscripts/unix/run_onchange_after_605-clone-my-repos.sh.tmpl` clones and pulls third-party repositories listed in `home/.chezmoidata/repos.json`; a mise config added upstream in one of them runs without a trust prompt.
- Files: as listed.
- Current mitigation: none.
- Recommendations: remove `~/Workspaces/Others` from `trusted_config_paths`.
- Covered by: not covered.

**Employer and client metadata in a public repository (Low-Medium):**
- Risk: internal registry and gateway hostnames (`home/dot_devin/mcp_config.json.tmpl`), a client's internal Git host and repository names (`home/.chezmoidata/repos.json`, `home/private_dot_config/glab-cli/private_config.yml.tmpl:80`), a client cloud account's registry URL (`home/dot_m2/settings.xml.tmpl`), a work identity (`home/private_dot_config/git/config.itau.inc.tmpl`) and the managed-machine hostnames used for profile detection (`home/.chezmoi.yaml.tmpl:56`) are public. This may conflict with employer policy and helps targeted phishing.
- Files: as listed.
- Current mitigation: none.
- Recommendations: keep work-specific data in an encrypted data file read with `fromYaml (include "<encrypted file>" | decrypt)`; detect managed machines with a non-identifying marker (an env var or local config) instead of hostnames.
- Covered by: not covered.

**Coding sessions retained in a memory bank without backup or retention policy (Low):**
- Risk: `home/dot_hindsight/coding-agent.json.tmpl:18-38` enables `retainSessions`, `autoSeed`, `codebaseSurvey` and `autoReflect`, so session content and git history from every project go to the VPS database, which has no backup (see Missing Critical Features); in this repository a session that prints rendered templates could carry secrets.
- Files: `home/dot_hindsight/coding-agent.json.tmpl`
- Current mitigation: the `AGENTS.md` rule against reading or decrypting `encrypted_*` files.
- Recommendations: don't run `chezmoi cat` or `execute-template` on secret-bearing templates inside agent sessions; define a retention policy per bank.
- Covered by: not covered.

## Performance Bottlenecks

**OmniRoute heap is 512 MB with no container limit and heavy fan-out (Medium):**
- Problem: `OMNIROUTE_MEMORY_MB=512` and `--max-old-space-size=512` (`home/dot_local/opt/stacks/omniroute/compose.yaml.tmpl:63-64`), no `deploy.resources.limits`, and no recorded measurement.
- Files: `home/dot_local/opt/stacks/omniroute/compose.yaml.tmpl`, `home/dot_local/opt/stacks/hindsight/compose.yaml.tmpl:57-62`, `home/dot_hindsight/coding-agent.json.tmpl:22-24`
- Cause: every LLM client goes through this one Node process. Hindsight allows 32 concurrent LLM calls with 300 s timeouts and 5 retries; clients run `autoReflect` with `reflectBudget: high`; `RATE_LIMIT_MAX_WAIT_MS=600000` (`compose.yaml.tmpl:66`) holds throttled requests for up to 10 minutes; Hermes uses the same gateway (`OMNIROUTE_BASE_URL`, `home/dot_local/opt/stacks/hermes/compose.yaml.tmpl:20`). A V8 heap OOM restarts the container and drops every in-flight request.
- Improvement path: measure with `docker stats` under real load, size the heap and `deploy.resources.limits.memory` together, lower `HINDSIGHT_API_LLM_MAX_CONCURRENT`, and reconsider the 10-minute wait.
- Covered by: HYG-05 (Phase 4).

**Container logs grow without rotation (Medium):**
- Problem: no compose file sets `logging:` options, and four components log at debug level (see Tech Debt).
- Files: every `home/dot_local/opt/stacks/*/compose.yaml.tmpl`, `home/dot_local/opt/dockge/compose.yaml.tmpl`
- Cause: Docker's default `json-file` driver keeps logs unbounded unless the daemon sets `log-opts`, and the repo doesn't manage `/etc/docker/daemon.json`.
- Improvement path: manage `daemon.json` with `max-size` and `max-file` from a VPS script, or add a shared `x-logging` anchor to each compose; alert on disk usage (REL-06).
- Covered by: not covered (REL-06 adds the disk alert only).

**Local CI render is slow on the Windows dev machine (Low):**
- Problem: `bash ci/render.sh gate` spawns one `chezmoi execute-template` per template per profile (`ci/render.sh:397-462`; 96 to 127 templates per profile); a full local gate on Windows Git Bash took about 30 minutes on 2026-12-04.
- Files: `ci/render.sh`, `ci/check-regressions.sh`
- Cause: one process per file, plus Git Bash process overhead.
- Improvement path: render profiles in parallel; reuse the base config across scripts (`CI_BASE_CONFIG` already allows it); use `--only` while iterating.
- Covered by: not covered.

**zsh history sized at one billion entries (Low):**
- Problem: `HISTSIZE=1000000000` and `SAVEHIST=$HISTSIZE` (`home/dot_zshrc.d/102-history.zsh.tmpl:1-2`).
- Files: `home/dot_zshrc.d/102-history.zsh.tmpl`
- Cause: zsh reads the whole file into memory in every shell; the dedupe options limit growth, and atuin (`home/dot_zshrc.d/200-atuin.zsh.tmpl`) already provides long-term search.
- Improvement path: a finite value (100k to 1M entries).
- Covered by: HYG-06 (Phase 4).

## Fragile Areas

**Hindsight memory pipeline:**
- Files: `home/dot_local/opt/stacks/caddy/Caddyfile.tmpl:58-72`, `home/dot_local/opt/stacks/hindsight/compose.yaml.tmpl`, `home/dot_local/opt/stacks/postgres/compose.yaml.tmpl`, `home/dot_local/opt/stacks/postgres/init-databases.sh:10-20`, `home/dot_hindsight/coding-agent.json.tmpl`, `home/dot_hermes/hindsight/private_config.json.tmpl`
- Why fragile: client writes succeed only while Caddy sends `/v1/*` and `/mcp/*` to port 8888; the client plugin treats HTTP 404 as "empty" (`AGENTS.md`), so a routing regression loses data without any error. Phase 2 moves the dashboard (the catch-all `handle` to `hindsight:9999`) to the tailnet and rewrites this block. Storage is the shared PostgreSQL with pgvector (database `hindsight`, `vector` extension created by `init-databases.sh`), not Qdrant; LLM work goes through OmniRoute with the model alias `for-hindsight` (`hindsight/compose.yaml.tmpl:54,57`), which exists only in OmniRoute's own data. The container healthcheck is commented out (`:191-198`). Hermes uses the in-network URL `http://hindsight:8888` and doesn't depend on Caddy.
- Safe modification: keep `handle /v1/*` and `handle /mcp/*` on the public Hindsight hostname in every Caddyfile change; after deploying, validate as D-10 describes (`/v1/...` answers API JSON, and `hindsight_sync_status` shows `gitlogPresent: true`).
- Test coverage: none (no assertion on the rendered routes, no smoke test).

**Files that applications rewrite but chezmoi owns:**
- Files: `home/dot_hermes/config.yaml.tmpl` (the 2,552-line upstream example with `_config_version: 56`, a key its own header says Hermes manages; no template directives), `home/dot_codex/private_config.toml.tmpl` (`[hooks.state]` hashes), `home/dot_claude/settings.json.tmpl` and `home/dot_qwen/settings.json.tmpl` (hooks written by the GSD and Hindsight installers), `home/private_dot_config/opencode/opencode.json.tmpl`
- Why fragile: `hermes update` migrations, installer runs and in-app settings changes rewrite these files, and the next `chezmoi apply` reverts them (or `chezmoi diff` shows permanent drift). The Hermes container mounts `~/.hermes` read-write (`home/dot_local/opt/stacks/hermes/compose.yaml.tmpl:15`).
- Safe modification: run `chezmoi diff` before applying on machines where these apps run; manage only user-owned keys with `modify_` templates, or seed once with `create_`; trim the Hermes file to the settings that differ from upstream defaults.
- Test coverage: render only.

**State sync scripts (`hermes-sync`, `omniroute-sync`):**
- Files: `home/dot_local/bin/executable_hermes-sync` (336 lines), `home/dot_local/bin/executable_omniroute-sync` (1,670 lines), `home/dot_zshrc.d/606-hermes.zsh.tmpl:25-30`
- Why fragile: they re-encrypt live state into the public repo (`chezmoi add --encrypt`). Their `doctor` checks look for forbidden files under `home/private_dot_hermes/` and `home/private_dot_omniroute/` (`executable_hermes-sync:43-53`, `executable_omniroute-sync:143-153`), but the sources live in `home/dot_hermes/` and `home/dot_local/opt/stacks/omniroute/`, so the guard can never fire. Headers and help text say "age" while the repo uses GPG. The suggested publish step is `git add . && git commit && git push` (`executable_hermes-sync:309`, `executable_omniroute-sync:1644-1646`, alias at `606-hermes.zsh.tmpl:27`), which publishes anything unencrypted that happens to sit in the source tree. They aren't templates, so CI never shellchecks them.
- Safe modification: point the forbidden patterns at the real source paths; stage explicit paths only; run `shellcheck` by hand until CI covers non-template scripts.
- Test coverage: none. Covered by: HYG-07 (Phase 3) for the "age" comments only.

**Cross-stack Docker networks and manual bootstrap:**
- Files: every `home/dot_local/opt/stacks/*/compose.yaml.tmpl`; `home/dot_local/opt/stacks/caddy/compose.yaml.tmpl:1-29`
- Why fragile: `edge-network` is `external: true` in every stack and no stack or script creates it (only `docs/stack-e-integracoes.md:178` documents it; the Caddy compose header, copied from OmniRoute, says `docker network create edge`, which is the wrong name). Stack-owned networks are external dependencies of other stacks: `postgres-network` (Hindsight, Synapse), `redis-network` and `qdrant-network` (OmniRoute), `omniroute-network` (Open WebUI), `hindsight-network` and `camofox-network` (Hermes). A fresh VPS or a restore fails until the networks exist and the stacks start in dependency order. Dead declarations add noise: `edge-network` in `home/dot_local/opt/stacks/postgres/compose.yaml.tmpl:57-58`, `omniroute-network` in `home/dot_local/opt/stacks/hindsight/compose.yaml.tmpl:238-239`, a `postgres_data` volume in `home/dot_local/opt/stacks/synapse/compose.yaml.tmpl:31-32`.
- Safe modification: create all shared networks idempotently in one VPS script or a dedicated networks stack; document the start order in the restore guide (BKP-04).
- Test coverage: `ci/compose-config.sh` validates each stack in isolation; missing network creators, start order and cross-stack port clashes go unchecked.

**`chezmoi apply` on the VPS has service side effects:**
- Files: `home/.chezmoiscripts/vps/run_once_after_505-install-dockge.sh.tmpl:21` (`docker compose up -d`), `home/.chezmoiscripts/linux/run_onchange_before_202-install-ubuntu-packages.sh.tmpl:12-15` (`apt upgrade -y` whenever the package list changes, which can upgrade Docker and restart every container), `home/.chezmoiscripts/vps/run_once_after_530-install-caddy.sh.tmpl`
- Why fragile: a config-only change can restart services or start a second Caddy.
- Safe modification: on the VPS, use `chezmoi apply --exclude=scripts` for config changes; move service operations into explicit commands or runbooks.
- Test coverage: none (CI never executes rendered scripts, by design, D-07).

**Profile detection by hostname substrings:**
- Files: `home/.chezmoi.yaml.tmpl:55-60` (managed machine and workplace by hostname), `home/.chezmoi.yaml.tmpl:112-127` (VPS: `vps`, `vnic`, `instance-`, or Ubuntu plus user `ubuntu` plus SSH plus no GUI), `home/.chezmoi.yaml.tmpl:149-151` (`macbook`, `dell3530`, `dell3520`), `home/.chezmoiignore.tmpl:90` (`omarchy`)
- Why fragile: renaming a machine silently changes which scripts run and which secrets land on it; a host whose name contains `vps` gets the VPS profile and its scripts (including `docker compose up -d` for Dockge). The template is only re-evaluated on `chezmoi init`.
- Safe modification: set `CHEZMOI_VPS` explicitly on the VPS and check the printed profile summary after `chezmoi init`; don't add more substring heuristics.
- Test coverage: none; the `ci/profiles/*.yaml` fixtures replace detection, and the drift check compares key names only.

**Synapse identity and federation:**
- Files: `home/dot_local/opt/stacks/synapse/compose.yaml.tmpl`, `home/dot_local/opt/stacks/synapse/data/homeserver.yaml.tmpl`, `home/dot_local/opt/stacks/caddy/Caddyfile.tmpl:27-30`
- Why fragile: `server_name` is tied to the primary domain (changing it needs a new database and signing key); the image is a commit-build tag (`ghcr.io/element-hq/synapse:sha-5e78aad`), not a release; the only listener is 8008 behind Caddy, and the repo has no federation delegation (no 8448 port, no `serve_server_wellknown`, no `/.well-known/matrix/server` handler), so inbound federation works only if a DNS SRV record outside the repo exists; `TZ` is `America/New_York`.
- Safe modification: decide whether federation is needed (a Phase 2 research item); if it is, add `serve_server_wellknown: true` or a Caddy `respond` for `/.well-known/matrix/server` and test with a federation tester; move to a release tag.
- Test coverage: none; `homeserver.yaml.tmpl` is rendered but not validated.

**Postgres initialization script:**
- Files: `home/dot_local/opt/stacks/postgres/init-databases.sh`
- Why fragile: it runs only against an empty volume; it isn't idempotent (`CREATE USER` and `CREATE DATABASE` without guards); it interpolates passwords into SQL string literals (`:12`, `:26`), so a quote in a password breaks initialization; and it is the only place that creates the `hindsight` database with the `vector` extension and the `synapse` database with `C` collation. It isn't a template, so CI doesn't shellcheck it.
- Safe modification: pass values with `psql -v` and `:'var'` quoting, guard with `DO $$ … IF NOT EXISTS`, and keep `pg_dumpall` (which includes roles) as the restore path.
- Test coverage: none.

**Ollama root-mode systemd override (dormant):**
- Files: `home/.chezmoiscripts/linux/run_once_after_504-install-ollama.sh.tmpl:93-123`
- Why fragile: it sets real-time scheduling (`CPUSchedulingPolicy=rr`) for a CPU-bound service and fixed `MemoryHigh=12G` / `MemoryMax=14G` limits written for a 16 GB host; it is inactive while `features.ollama.install` is `false` (`home/.chezmoi.yaml.tmpl:190-193`).
- Safe modification: drop the real-time policy and take the limits from data before enabling Ollama anywhere.
- Test coverage: `ci/check-regressions.sh` (A4) only checks that `OLLAMA_HOST` renders.

## Scaling Limits

**Single VPS with shared stateful services:**
- Current capacity: 13 stacks plus Dockge on one Oracle Always Free instance. Memory limits exist only for Hermes (4 GB, `home/dot_local/opt/stacks/hermes/compose.yaml.tmpl:28-32`) and Camofox (3 GB, `home/dot_local/opt/stacks/camofox/compose.yaml.tmpl:52-56`); Redis caps itself at 512 MB (`home/dot_local/opt/stacks/redis/compose.yaml.tmpl:11-12`). PostgreSQL (Hindsight and Synapse), Qdrant (OmniRoute's `omniroute-memory` collection, `home/dot_local/opt/stacks/omniroute/compose.yaml.tmpl:42-50`), Synapse, Hindsight, OmniRoute, Open WebUI and Ollama are unbounded.
- Limit: one runaway service (an Ollama model load, an OmniRoute leak) can push the host into OOM and take the others down; the disk is shared with unrotated logs.
- Scaling path: per-service memory limits sized from measured usage; backup and tested restore for the single point of failure (Phase 3). Replicas, clustering and load balancing are out of scope (`.planning/PROJECT.md`).

**Redis evicts quota keys under memory pressure:**
- Current capacity: `--maxmemory 512mb --maxmemory-policy allkeys-lru` (`home/dot_local/opt/stacks/redis/compose.yaml.tmpl:11-12`), used by OmniRoute as `QUOTA_STORE_DRIVER=redis` (`home/dot_local/opt/stacks/omniroute/compose.yaml.tmpl:38-40`).
- Limit: when memory fills, Redis silently evicts quota and rate-limit counters, which resets the limits.
- Scaling path: `volatile-lru` or `noeviction` for the quota store, or monitor `evicted_keys`.

## Dependencies at Risk

**OmniRoute, the single gateway for every LLM client:**
- Risk: a third-party project whose image changed publisher (`ghcr.io/cheaper-inference/omniroute:3.8.54-web-bun` in compose; `diegosouzapw/...` in the orphan Dockerfile and the commented service).
- Impact: Claude Code, Codex, opencode, openclaude, Hermes and Hindsight all stop if it breaks (Open WebUI also joins `omniroute-network`). The model aliases the clients use (`reasoning`, `omniroute/coding`, `omniroute/code`, `for-hindsight`, …) and the provider keys live in OmniRoute's data directory (`~/.local/opt/stacks/omniroute/data`), which `omniroute-sync` exports only in part.
- Migration plan: a single version source (REL-03); watch upstream; keep an OpenAI-compatible fallback such as LiteLLM in mind; back up the data directory (BKP-01).

**Hindsight (PostgreSQL with pgvector, not Qdrant):**
- Risk: `ghcr.io/vectorize-io/hindsight:1.2.3` keeps memories and embeddings in the shared PostgreSQL through pgvector (`HINDSIGHT_API_DATABASE_BACKEND: postgresql`, `HINDSIGHT_API_VECTOR_EXTENSION: pgvector`, `home/dot_local/opt/stacks/hindsight/compose.yaml.tmpl:33-38`); it doesn't use the Qdrant stack. The database image `pgvector/pgvector:pg18` floats across PostgreSQL 18 minor and pgvector releases. LLM extraction depends on OmniRoute (`:47-62`). The client plugin updates itself (`home/dot_hindsight/coding-agent.json.tmpl:42`) and is installed with a malformed command (see Known Bugs).
- Impact: losing the Postgres volume loses all memories (there is no backup yet); an OmniRoute outage stops retain and reflect; a pgvector bump can change index behavior unreviewed.
- Migration plan: `pg_dumpall` backups (BKP-01); pin the Postgres image to a full version; pin the plugin.

**Synapse:**
- Risk: pinned to a commit-build tag (`sha-5e78aad`) instead of a release, so it's unclear which release and which security fixes it contains; every upgrade needs a manual tag choice.
- Impact: missed security fixes and risky jumps when an upgrade finally happens.
- Migration plan: move to release tags, read the release notes for each upgrade, and back up Postgres and `./data` (media store) first.

**Fast-moving agent stacks:**
- Risk: Hermes (`nousresearch/hermes-agent:v0.23.6`, with config-schema migrations), Camofox (`ghcr.io/jo-inc/camofox-browser:1.19.0`) and OpenKnowledge (`@inkeep/open-knowledge`, built unpinned) change quickly.
- Impact: upgrades can change config schemas or behavior; the committed Hermes example config drifts from the image.
- Migration plan: upgrade one stack at a time with a rollback tag; keep only overridden settings in the Hermes config.

## Missing Critical Features

**Backup and tested restore:**
- Problem: nothing backs up PostgreSQL (Hindsight memories and embeddings, Synapse), Qdrant (OmniRoute memory), the named volumes (`openwebui_data`, `openknowledge-data`, `qdrant_data`, `postgres_data`, `redis-data`, `caddy_data`) or the bind-mounted state (`~/.local/opt/stacks/synapse/data` with the media store, `~/.local/opt/stacks/omniroute/data`, `~/.hermes`, Camofox profiles, `~/.local/share/apps/uptime-kuma`, `~/.local/share/apps/dockge`). `hermes-sync` and `omniroute-sync` version only selected config, and only into the public repo.
- Blocks: recovery from disk or instance loss; moving to another VPS.
- Covered by: BKP-01..BKP-04 (Phase 3). The BKP-01 list (Postgres, Qdrant, Open WebUI, OpenKnowledge, Uptime Kuma, Dockge) leaves out the Synapse media store, the OmniRoute data directory and the Hermes runtime state; extend it.

**Versioned record of the Oracle security list:**
- Problem: the only effective firewall for Docker-published ports lives in the Oracle console, and the repository has no copy of its rules.
- Blocks: auditing what is exposed, recreating the instance safely, and NET-04 (reducing the list to 80/443).
- Covered by: NET-01 and NET-04 (Phase 2).

**GPG key recovery procedure:**
- Problem: no documented offline backup and no import-before-first-apply procedure; `README.md:206` only warns.
- Blocks: bootstrapping a new machine or recovering after losing the key.
- Covered by: SEC-03 (Phase 3).

**Resource alerting and service health:**
- Problem: Uptime Kuma runs, but its monitors live only in its data directory; there are no disk, memory or certificate-expiry alerts; the Hindsight healthcheck is commented out (`home/dot_local/opt/stacks/hindsight/compose.yaml.tmpl:191-198`); logs aren't rotated.
- Blocks: noticing problems before services fall over.
- Covered by: REL-06 (Phase 3).

**Secret scanning:**
- Problem: `.forgejo/workflows/validate.yml` has no secret-scanning step; the plaintext Maven credential went in unnoticed.
- Blocks: catching plaintext secrets before they reach the public remote.
- Covered by: not covered. Add a pinned scanner with SHA-256 verification in `ci/bootstrap-tools.sh` (e.g. gitleaks) that skips `encrypted_*` paths, consistent with D-09, plus a local pre-commit hook.

## Test Coverage Gaps

Baseline: `.forgejo/workflows/validate.yml` runs `ci/render.sh gate` (fixtures `linux-arch`, `linux-user` for the Zup WSL machine, `vps`, `macos` and `termux`; every `*.tmpl` that `.chezmoiignore.tmpl` keeps; `shellcheck --severity=warning` on rendered scripts; fixture key drift), `ci/check-regressions.sh` (13 checks: A4, A5, three M2 checks, M4, B7, HW-103, HW-104 and four REL-04 checks), `ci/test-release-helpers.sh` (9 cases), `ci/self-test.sh` (7 mutations) and `ci/compose-config.sh` (`docker compose config -q` on 14 compose files). A local run of the gate on 2026-12-04 rendered all five profiles with zero render failures (shellcheck stubbed locally).

**Non-template shell scripts are never linted:**
- What's not tested: shellcheck runs only on rendered `*.tmpl` candidates (`ci/render.sh:211-229`, `:434-457`).
- Files: `home/dot_local/bin/executable_hermes-sync`, `home/dot_local/bin/executable_omniroute-sync`, `home/dot_local/opt/stacks/openknowledge/entrypoint.sh`, `home/dot_local/opt/stacks/postgres/init-databases.sh`, `home/dot_screenlayout/executable_i3_detect_displays.sh`, `ci/*.sh`
- Risk: quoting and syntax bugs in about 2,000 lines of sync logic and in container entrypoints ship unnoticed.
- Priority: Medium

**Caddyfile and Synapse config are rendered but not validated:**
- What's not tested: no `caddy adapt` or `caddy validate`, no assertion on routes (e.g. `/v1/*` to `hindsight:8888`), no YAML or schema check for `homeserver.yaml.tmpl` and its log config.
- Files: `home/dot_local/opt/stacks/caddy/Caddyfile.tmpl`, `home/dot_local/opt/stacks/synapse/data/homeserver.yaml.tmpl`
- Risk: Phase 2 rewrites the Caddyfile (tailnet binds, removed listeners, Hindsight routes); a syntax error takes every public service down, and a lost route silently drops Hindsight writes.
- Priority: High (before Phase 2 implementation). Add a pinned, checksum-verified `caddy` binary to `ci/bootstrap-tools.sh`, run `caddy adapt --adapter caddyfile` on the `vps` render, and assert the Hindsight routes in `ci/check-regressions.sh`.

**Windows, Itau and omarchy paths, and per-profile secret placement:**
- What's not tested: there is no Windows or Itau fixture in `ci/profiles/`; the four `home/.chezmoiscripts/windows/*.ps1.tmpl` scripts are never rendered or linted (a manual render with a Windows/Itau override succeeds); the Itau and omarchy blocks of `home/.chezmoiignore.tmpl` and `home/private_dot_config/git/config.itau.inc.tmpl` are never exercised; nothing asserts which encrypted targets each profile receives.
- Files: `ci/profiles/`, `home/.chezmoiignore.tmpl`, `home/.chezmoiscripts/windows/`
- Risk: the profile-scoping problems under Security Considerations stay invisible, and Windows regressions show up only on the work machine.
- Priority: Medium

**Cross-stack composition:**
- What's not tested: host-port collisions between stacks (the 3001 clash passes), external networks without a creator (`edge-network`), start order, and variables a compose references but its encrypted `.env` lacks (warnings are filtered out, `ci/compose-config.sh:87-88`).
- Files: `ci/compose-config.sh`, `home/dot_local/opt/stacks/*/compose.yaml.tmpl`
- Risk: stack startup failures show up only on the VPS or during a restore.
- Priority: Medium

**Behavior that renders fine but is wrong:**
- What's not tested: CI never executes rendered scripts (D-07), so semantic bugs pass: the `npm install … install all` line, the Composio install/PATH mismatch, the Termux key path, the `hermes-sync-push` alias quoting, and `github_latest_tag` returning 0 (case 4 in `ci/test-release-helpers.sh` doesn't check the status).
- Files: `ci/check-regressions.sh`, `ci/test-release-helpers.sh`
- Risk: broken installs on real machines while CI stays green.
- Priority: Medium

**Open review findings in the CI battery:**
- What's not tested: WR-01 (`ci/self-test.sh:195` flattens multi-line baseline failures), IN-01 (GNU-only `cp --parents` and `sed` in `ci/self-test.sh:36,118` and `ci/check-regressions.sh`), IN-02 (on Windows, `ci/bootstrap-tools.sh:134-140` uses the preinstalled chezmoi instead of the pinned version); all three are "open" in `.planning/phases/01-apply-em-todo-perfil-e-ci/01-REVIEW-DISPOSITION.md`.
- Files: `ci/self-test.sh`, `ci/check-regressions.sh`, `ci/bootstrap-tools.sh`
- Risk: harder diagnosis, and local runs on Windows or macOS that diverge from CI.
- Priority: Low

---

*Concerns audit: 2026-12-04*
