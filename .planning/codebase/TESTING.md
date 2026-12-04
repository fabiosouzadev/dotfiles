---
last_mapped_commit: 03c540a4562c5dfb137d0506d41f080e78b910d4
last_mapped_at: 2026-12-04
---
# Testing Patterns

**Analysis Date:** 2026-12-04

Scope: validation of the chezmoi source dir `home/` without applying it. Everything here renders templates and inspects the output; nothing executes a rendered script or runs `chezmoi apply` (Phase 1 decision D-07). The user-facing pt-BR version is `docs/convencoes-e-testes.md`, section 6.

## Test Framework

**Runner:**
- No test framework (no bats, shunit2 or pytest). The suite is six Bash scripts in `ci/` that drive real, pinned tools: chezmoi v2.74.2 (`execute-template`, `target-path`), shellcheck v0.11.0, jq 1.8.2 and docker-compose v5.8.0. `ci/bootstrap-tools.sh:35-58` pins each download with a SHA-256.
- CI: Forgejo Actions on Codeberg, `.forgejo/workflows/validate.yml`, on the hosted `codeberg-small` runner.
- Config: `.forgejo/workflows/validate.yml`, fixtures in `ci/profiles/*.yaml`. No `.shellcheckrc`.

**Assertion Library:**
- None. Assertions are `grep -qxF` (exact line), `grep -qF` (substring), `grep -qE` (regex), `[ "$A" = "$B" ]` and exit codes. A failing check prints a one-line reason and returns 1.

**Run Commands:**
```bash
bash ci/bootstrap-tools.sh                         # pinned tools into ${TMPDIR:-/tmp}/dotfiles-ci-tools
bash ci/render.sh gate                             # render + shellcheck + fixture drift, all 5 profiles
bash ci/render.sh gate linux-arch                  # one profile
bash ci/render.sh gate --list --only home/dot_zshrc.d/termux.zsh.tmpl termux   # print RENDERED lines, filter by source path
CI_KEEP_WORK=1 bash ci/render.sh gate vps          # keep the rendered tree; prints "WORK DIR: <path>"
bash ci/render.sh one vps home/dot_local/opt/stacks/caddy/compose.yaml.tmpl    # one file to stdout (no ignore filter, no shellcheck)
bash ci/render.sh one macos home/.chezmoiscripts/darwin/run_once_after_504-install-ollama-darwin.sh.tmpl '{"features":{"ollama":{"install":true}}}'
bash ci/render.sh drift                            # fixture key drift only
bash ci/check-regressions.sh                       # 13 named regression checks
bash ci/test-release-helpers.sh                    # 9 hermetic helper cases (run from the repo root)
bash ci/self-test.sh                               # 7 mutations: proves the checks go red
bash ci/compose-config.sh                          # docker compose config -q on the 14 stack files
```
- No watch mode and no coverage command.
- `bootstrap-tools.sh` on Linux downloads all four tools when `CI_FORCE_PINNED=1` (set by the workflow) and otherwise only the ones missing from `PATH`. On Windows (Git Bash, `MINGW*|MSYS*|CYGWIN*`) it always downloads `shellcheck.exe` and `jq.exe`, requires `chezmoi` already on `PATH` (exit 2 otherwise) and only warns when `docker compose` is missing; `ci/compose-config.sh` then falls back to `docker compose` or `docker-compose` from `PATH` (`ci/bootstrap-tools.sh:95-146`, `ci/compose-config.sh:22-34`). It prints one `TOOL <name> <version> <path>` line per tool.
- Every script except `test-release-helpers.sh` runs from any directory: `render.sh`, `compose-config.sh`, `check-regressions.sh` and `self-test.sh` derive `SOURCE_ROOT` from their own location (override it with the env var). `ci/test-release-helpers.sh:92-96` reads `home/.chezmoitemplates/...` relative to the current directory, so run it from the repo root.
- The harness needs GNU userland (`realpath --relative-to`, `sed -i -E`, GNU `sed` ranges, `cp --parents -t`). It runs on Linux and Windows Git Bash, not on macOS BSD tools (`01-REVIEW.md` IN-01). On Windows the full gate takes minutes and `self-test.sh` several more (each chezmoi call costs about 0.6 s and every mutation copies the tree). Windows uses the preinstalled chezmoi, which may differ from the 2.74.2 pin (IN-02).
- Agents: validate with `bash ci/render.sh one|gate`, not with `chezmoi execute-template`, `chezmoi diff` or `chezmoi apply --dry-run`. Those use the real config and call GPG for `decrypt` and `encrypted_*` files, which agents must not do (`AGENTS.md`). The CI scripts never decrypt.

## CI Pipeline

| Job | Timeout | Steps (all `run: bash ci/<script>`) |
|-----|---------|-------------------------------------|
| `templates` | 15 min | checkout → `bootstrap-tools.sh` → `render.sh gate` → `check-regressions.sh` → `test-release-helpers.sh` → `self-test.sh` |
| `compose` | 5 min | checkout → `bootstrap-tools.sh` → `compose-config.sh` |

- Triggers: `push` to `main` and `workflow_dispatch` (`.forgejo/workflows/validate.yml:17-21`). There are no PR runs.
- `concurrency: validate-${{ github.ref }}` with `cancel-in-progress: true`; env `CI_FORCE_PINNED: "1"` and `CI_TOOLS_DIR: /tmp/dotfiles-ci-tools`.
- Checkout is `https://data.forgejo.org/actions/checkout@<commit sha>  # v4.4.0`, fully qualified and pinned (T-01-03).
- No `secrets.*`, no GPG key and no use of the automatic token (D-09, T-01-19). Run logs are public; they show only paths, PASS/FAIL lines and the placeholder string.
- Keep the workflow steps as one-line `bash ci/<script>.sh` calls, so a local run is the same as the CI run.
- Actions must be enabled once in the repository settings. Plan B, if the hosted runner is unavailable: a self-hosted `forgejo-runner` with its own label replacing `runs-on: codeberg-small` in both jobs (`docs/convencoes-e-testes.md`, "Plano B"), not on the production VPS.

**Status on 2026-12-04: red.**
- Codeberg Actions API (`GET https://codeberg.org/api/v1/repos/fabiosouzadev/dotfiles/actions/tasks`): runs 37 to 52 failed on both jobs (run 41 `templates` was cancelled). Run 37 is commit `9267716` (2026-12-03) and run 52 is HEAD `03c540a`. The last green run is 35 on `af2cfe6`; the first green run of the workflow is 22 on `6678b9a`.
- `git diff af2cfe6 9267716` changes one file: `home/dot_local/opt/stacks/hermes/compose.yaml.tmpl` gains `env_file: - {{ .chezmoi.homeDir }}/.hermes/.env` (commit `8ff6f5b`). `ci/compose-config.sh:79-80` only creates `$STACK_DIR/.env`, so `docker compose config -q` cannot find `/home/ubuntu/.hermes/.env` on the runner; Compose rejects a missing required `env_file`. The `templates` job fails on the same stack because `ci/self-test.sh:200` runs `compose-config.sh` as a baseline probe and stops with `SELF-TEST FAILED (baseline falhou; …)`. The run logs are not readable anonymously, so the mechanism is inferred from the diff.
- Fix options for the planner: point `env_file` at `.env` in the stack directory (for example a chezmoi `symlink_` entry to `~/.hermes/.env`), use the long `env_file` syntax with `required: false`, or make `ci/compose-config.sh` render with a fixture home under its work dir and stub absolute env files there. Until it is fixed, a red run says nothing about new changes.

## Test File Organization

**Location:**
- `ci/` at the repo root, outside the chezmoi source dir (`.chezmoiroot` is `home`), so nothing in `ci/` is ever applied to `$HOME`. No tests live in `home/`.

**Naming:**
- `ci/<verb>-<noun>.sh`: `check-*` asserts rendered output, `test-*` runs hermetic unit tests, `self-test.sh` is the mutation meta-test, `render.sh` and `compose-config.sh` are the gates.
- Fixtures: `ci/profiles/<platform>[-<variant>].yaml`, each opening with a two-line pt-BR comment that names the simulated machine and the bug it covers.

**Structure:**
```
ci/
├── bootstrap-tools.sh       # pinned tool install with SHA-256 check
├── render.sh                # harness: base-config | one | gate | drift
├── compose-config.sh        # docker compose config -q per stack
├── check-regressions.sh     # 13 named assertions on rendered output
├── test-release-helpers.sh  # 9 hermetic cases with a fake curl
├── self-test.sh             # 7 mutations in throwaway copies
└── profiles/
    ├── linux-arch.yaml      # EndeavourOS desktop, Ollama root mode (A4)
    ├── linux-user.yaml      # Zup-managed WSL Ubuntu 24.04, Ollama user mode (M4)
    ├── vps.yaml             # Oracle VPS, Ubuntu 24.04 arm64, headless over SSH
    ├── macos.yaml           # Apple Silicon, simulated on the Linux runner (D-06)
    └── termux.yaml          # Android Termux, no sudo/systemd (A5)
```

## Test Structure

**Suite Organization (`ci/check-regressions.sh`):**
```bash
# M4: reinstalar o Ollama em modo user apagava ~/.ollama inteiro (models e
# chave de identidade). Só o binário e a lib podem ser removidos.
c_m4() {
  render_or_fail linux-user "home/.chezmoiscripts/linux/run_once_after_504-install-ollama.sh.tmpl" || return 1
  grep -qxF 'rm -f "$INSTALL_DIR/bin/ollama"' <<<"$RENDER_OUT" \
    || { echo 'sem rm -f "$INSTALL_DIR/bin/ollama"'; return 1; }
  if grep -qE '^[[:space:]]*rm -r[f]* +("?\$HOME|~)/\.ollama/?"?[[:space:]]*$' <<<"$RENDER_OUT"; then
    echo 'remove $HOME/.ollama inteiro'
    return 1
  fi
}

run M4 "Ollama user mode preserves ~/.ollama (M4)" c_m4
```
`run ID DESC FUNC` prints `PASS <id>: <desc>` or `FAIL <id>: <reason>`. The script ends with `REGRESSIONS OK (checks=13)` or `REGRESSIONS FAILED (failed=N of 13)` and exits 1 on any failure (`ci/check-regressions.sh:63-77`, `:221-227`).

| ID | Profile (+ override) | Template | Asserts |
|----|----------------------|----------|---------|
| A4 | linux-arch | `linux/run_once_after_504-install-ollama.sh.tmpl` | exact `Environment=OLLAMA_HOST=<loopback>:11434` line (the first entry of `features.ollama.environments` in `home/.chezmoidata/ollama.yaml`) |
| A5 | termux | `dot_zshrc.d/termux.zsh.tmpl` | contains `qr-ssh()` |
| M2-composio | linux-arch | `unix/run_once_after_590-install-ai-tools.sh.tmpl` | contains `Installing composio (Curl)` |
| M2-multiplexer | linux-arch | same | contains `Installing herdr (Curl)` |
| M2-off | linux-arch + `{"features":{"hermes":{"composio":{"enabled":false}}}}` | same | no `Installing composio` |
| M4 | linux-user | `linux/run_once_after_504-install-ollama.sh.tmpl` | exact `rm -f "$INSTALL_DIR/bin/ollama"`, no `rm -rf $HOME/.ollama` |
| B7 | macos + `{"features":{"ollama":{"install":true,"version":"v0.40.18"}}}` | `darwin/run_once_after_504-install-ollama-darwin.sh.tmpl` | exact `OLLAMA_VERSION="v0.40.18"` |
| HW-103 | linux-arch + `{"features":{"rtl8821ce":{"install":true}}}` | `linux/run_once_before_103-install-rtl8821ce-driver.sh.tmpl` | contains `rtl8821ce-dkms-git` |
| HW-104 | linux-arch + `{"settings":{"linuxonmac":true}}` | `linux/run_once_before_104-install-cirrus-driver-for-macbook.tmpl` | contains `linux-headers` |
| REL04-lazygit | linux-arch | `unix/run_once_after_529-install-lazygit.sh.tmpl` | `github_latest_tag jesseduffield/lazygit`, no pipe into `grep`/`sed` |
| REL04-atuin | linux-arch | `unix/run_once_after_536-install-atuin.sh.tmpl` | `github_latest_tag atuinsh/atuin`, no pipe into `grep`/`sed` |
| REL04-glab | linux-user | `unix/run_once_after_528-install-glab.sh.tmpl` | `gitlab_latest_tag 34675721`, `GLAB_OS="darwin"`, no `grep -P` |
| REL04-ollama | linux-user; macos + `install:true` | both Ollama installers | `github_latest_tag ollama/ollama` |

Regression IDs come from `docs/pontos-de-atencao.md` and `.planning/phases/01-apply-em-todo-perfil-e-ci/`.

**Gate output (`ci/render.sh gate`):** one line per problem (`RENDER FAIL [<profile>] <source>: <first chezmoi error line>`, `SHELLCHECK [<profile>] <source>: <gcc finding with SCxxxx>`, `DRIFT [<profile>] missing <section>.<key>`), then `PROFILE <p>: rendered=N render_failures=X shellchecked=M shellcheck_failures=Y drift=D` per profile and finally `GATE OK` (exit 0) or `GATE FAILED` (exit 1). Exit 2 means a usage error, a D-09 violation, a `!` pattern in `.chezmoiignore.tmpl`, or an `--only` filter that matched nothing.

**How the gate works (`ci/render.sh cmd_gate`):**
1. Render a base config once on the host: `CHEZMOI_SKIP_SHELL_PROBES=1 chezmoi --persistent-state <tmp> --source <repo> execute-template --init --stdinisatty=false < home/.chezmoi.yaml.tmpl` (`:48-63`). A failure prints `RENDER FAIL [config] home/.chezmoi.yaml.tmpl`.
2. Candidates: every `home/**/*.tmpl` (139 files) except paths containing `/encrypted_`, `home/.chezmoitemplates/*`, `home/.chezmoidata/*`, `home/.chezmoi.yaml.tmpl` and `home/.chezmoiignore.tmpl` (`:211-237`).
3. Drift: for `settings`, `dirs`, `features`, `gpg`, compare `{{ keys .<section> | sortAlpha | join "\n" }}` from the base config against the same expression rendered from an empty `{}` config plus the fixture (`:258-282`).
4. Per profile: render `.chezmoiignore.tmpl` with the fixture, map candidates to targets with one batch `chezmoi target-path` call, and drop targets matching `[[ $t == $p || $t == $p/* ]]` (`:289-365`). `home/.chezmoiexternals/*.tmpl` are always rendered, with no ignore filter.
5. Render each kept candidate from a CR-stripped, decrypt-stubbed copy, then shellcheck it if its target is under `.chezmoiscripts/` (not `.ps1`) or ends in `.sh` and the output is not whitespace-only (`:396-462`).

**Patterns:**
- Setup: generate one base config and reuse it. `check-regressions.sh` and `compose-config.sh` export it as `CI_BASE_CONFIG`, so each `render.sh one` call skips regeneration (`ci/check-regressions.sh:21-31`). Do the same for repeated local renders: `bash ci/render.sh base-config /tmp/base.yaml && CI_BASE_CONFIG=/tmp/base.yaml bash ci/render.sh one …`.
- Teardown: `mktemp -d` plus `trap … EXIT`, written `rm -rf "${work:-}"` so it survives `set -u` after `local` leaves scope (`ci/render.sh:74-76`). `ci/self-test.sh:19-26` records every copy in `COPIES` and removes them all in `cleanup`.
- Assertions: use exact lines (`grep -qxF`) when the rendered line is stable, substrings (`grep -qF`) when it sits inside other text (`GLAB_OS="darwin"` is inside a `case` arm), and negative checks as `! grep -qF … || { echo …; return 1; }` or `if grep -qE …; then echo …; return 1; fi`.
- Capture exit codes under `set -e` with `out="$(…)" && rc=0 || rc=$?` (`ci/self-test.sh:67-68`).
- Mutation probes check both the exit code and an expected output line, so a red run caused by something else does not count (`gate_fails COPY EXPECTED_LINE ONLY PROFILE`, `ci/self-test.sh:76-88`).
- Hardcoded totals: `TOTAL=13` (`ci/check-regressions.sh:17`) and `MUTATIONS=7` (`ci/self-test.sh:15`) feed the summary lines; update them when you add a check. `test-release-helpers.sh` counts cases itself but its header comment says "9 test cases".

## Mocking

**Framework:** None. Stubs are built with `sed`, `PATH` shadowing and chezmoi data overrides.

**Patterns:**

1. Decrypt stub (D-09), applied to a CR-stripped temp copy and never to the original (`ci/render.sh:91-103`, repeated at `:404-411`):
```bash
tr -d '\r' < "$source_path" > "$stubbed"
sed -i -E 's/(joinPath[^|}]*[|][[:space:]]*include|include[[:space:]]+[^|}]+)[[:space:]]*[|][[:space:]]*decrypt/"ci-placeholder-secret"/g' "$stubbed"
if grep -qw decrypt "$stubbed"; then
  echo "ERROR: D-09: decrypt survived stubbing in $source_path" >&2
  rm -rf "$work"
  exit 2
fi
```
`{{ include $omniroute_key | decrypt | trim }}` becomes `{{ "ci-placeholder-secret" | trim }}`. It covers the 13 decrypt calls in 10 templates. Paths containing `encrypted_` never become candidates (`:214-217`, rechecked at `:231-237`); `ci/self-test.sh:35` prunes `*/encrypted_*` when copying the tree and exits 2 if one slipped through (`:42-46`). The workflow has no GPG key, and `--skip-secrets` is not used because `include` would still read the ciphertext.

2. Machine identity through fixtures: every profile render passes `--override-data-file ci/profiles/<p>.yaml` on top of the base config, and checks can add `--override-data '<json>'` (deep-merged, later flag wins). The fixtures override `.chezmoi.os`, `arch`, `hostname`, `username` and `homeDir` (the Linux ones also `osRelease` and `kernel`), so macOS and Termux render on the Linux runner (D-06).

3. Isolated chezmoi state: every chezmoi call passes a temporary `--persistent-state $work/state.boltdb` and `--source $SOURCE_ROOT`; template renders also pass `--cache $work/cache`, `--destination $work/dest` and `--no-tty`. Only `execute-template` and `target-path` run, so the user's chezmoi state and `$HOME` are never written. Fixture-only renders use an empty `{}` config file, because `/dev/null` breaks native Windows chezmoi with `invalid config: //./nul` (`ci/render.sh:253-256`).

4. Fake curl on `PATH` (`ci/test-release-helpers.sh:36-88`): a heredoc script logs every argument to `$FAKE_CURL_LOG` and answers by `FAKE_CURL_MODE` (condensed; `gitlab-ok` and the unknown-mode branch omitted):
```bash
case "$MODE" in
  github-ok)  echo '{"tag_name":"v1.2.3"}'; exit 0 ;;
  http-error) exit 22 ;;
  bad-json)   echo '<html>'; exit 0 ;;
  null-tag)   echo '{"tag_name":null}'; exit 0 ;;
  bad-tag)    echo '{"tag_name":"latest"}'; exit 0 ;;
esac
```
The helpers are sourced from CR-stripped copies of `common/script_helper` and `common/script_release_helpers`, with the leading Go comment removed (`sed '/^{{\/\*/,/^\*\/}}/d'`, `:96-97`). Each case runs in a subshell with `set +e` and `eval` (`run_case`, `:109-133`).

5. Empty `.env` per stack (`ci/compose-config.sh:79-80`): the real `.env` files are encrypted, so `config -q` sees an empty one; missing-variable warnings are expected, and the first non-`WARN` stderr line is reported (`:88`).

**What to Mock:**
- Secrets (always), host identity and OS (fixtures), network (fake curl), env files, shell probes (`CHEZMOI_SKIP_SHELL_PROBES=1`).

**What NOT to Mock:**
- chezmoi's template engine and target mapping (use the pinned binary), shellcheck, Compose's parser.
- Never execute rendered scripts or run `chezmoi apply` (D-07). Never use `chezmoi managed` or `chezmoi archive`: they pull about 146 MB of `.chezmoiexternals` archives.
- Never read, copy or decrypt `encrypted_*` files (D-09).

## Fixtures and Factories

**Test Data (`ci/profiles/vps.yaml`, excerpt):**
```yaml
# Perfil simulado: VPS Oracle (Ubuntu 24.04, usuário ubuntu, headless, via SSH).
# Espelha o que home/.chezmoi.yaml.tmpl calcula nessa máquina. Usado com --override-data-file.
chezmoi:
  os: linux
  arch: arm64
  hostname: instance-ci
  username: ubuntu
  homeDir: /home/ubuntu
  osRelease: {id: ubuntu, idLike: debian, name: Ubuntu, versionID: "24.04", versionCodename: noble, ubuntuCodename: noble}
settings:
  vps: true
  ephemeral: false
  headless: true
  # … all 24 settings keys …
features:
  sudo: {enabled: true}
  systemd: {enabled: true}
  # …
  ollama: {install: false, mode: root}
gpg:
  program: /usr/bin/gpg
```

| Profile | `.chezmoi.os` / `osid` | `profile` / `workplace` | Notable values | Exercises |
|---------|------------------------|-------------------------|----------------|-----------|
| `linux-arch` | linux / `linux-endeavouros` | personal / "" | GUI, sudo + systemd, `ollama: {install: true, mode: root}` | A4, Arch-only scripts (`script_arch_based_only`) |
| `linux-user` | linux / `linux-ubuntu` (WSL) | work / `Zup` | headless, no sudo/systemd, `ollama: {install: true, mode: user}` | M4, Zup-only glab, Ubuntu scripts |
| `vps` | linux arm64 / `linux-ubuntu` | vps / "" | `vps: true`, `ssh: true`, i3/niri off | `vps/` scripts, all compose renders |
| `macos` | darwin / `darwin` | personal / "" | GUI, `ollama.install: false`, Homebrew gpg | `darwin/` scripts (B7 through an override) |
| `termux` | android / `android` | personal / "" | `termux: true`, no sudo/systemd | A5, `termux/` scripts |

Rules:
- Every key that `home/.chezmoi.yaml.tmpl` computes under `settings`, `dirs`, `features` and `gpg` must exist in all five fixtures. A missing key silently takes the runner's value; Forgejo sets `CI=true`, which makes `settings.ephemeral` true and turns every guarded script into `exit 0`. `bash ci/render.sh drift` lists the gap as `DRIFT [<profile>] missing <section>.<key>` and fails the gate.
- Drift compares key names, not values, and skips `chezmoi.*` and the top-level `pager`. Keep values realistic by hand.
- `home/.chezmoidata/` is not mocked: the real data loads for every profile.
- Keep fixtures as "the machine as detected" and put per-check tweaks in inline override JSON.

**Location:**
- `ci/profiles/*.yaml`; override JSON strings inline in `ci/check-regressions.sh`; canned HTTP bodies inline in the fake curl heredoc of `ci/test-release-helpers.sh`.

## Coverage

**Requirements:** None enforced; there is no coverage tool. What the gate covers: each of the 139 non-encrypted template candidates renders for every profile where `.chezmoiignore.tmpl` keeps it, rendered scripts pass shellcheck at warning level, and the 14 compose files pass `docker compose config -q`.

**View Coverage:**
```bash
bash ci/render.sh gate --list                      # RENDERED [<profile>] <source> for every rendered template
bash ci/render.sh gate --list vps | grep -c '^RENDERED'
```

**Not covered:**
- Windows: no fixture, so the four `home/.chezmoiscripts/windows/*.ps1.tmpl` scripts and `home/.chezmoidata/windows/*` never render, and nothing lints PowerShell.
- Shell files that are not templates are never shellchecked: `home/dot_local/bin/executable_omniroute-sync` (1,670 lines), `home/dot_local/bin/executable_hermes-sync` (336), `home/dot_local/opt/stacks/postgres/init-databases.sh`, `home/dot_local/opt/stacks/openknowledge/entrypoint.sh`, `home/dot_screenlayout/executable_i3_detect_displays.sh`, `home/dot_bashrc`.
- zsh: `home/dot_zshrc.tmpl` and `home/dot_zshrc.d/*.zsh.tmpl` are only checked for render errors; their targets end in `.zsh`, so no shellcheck, and nothing runs `zsh -n`.
- Caddyfile: `home/dot_local/opt/stacks/caddy/Caddyfile.tmpl` renders but is never validated (`caddy validate` / `caddy adapt` are not run). Phase 2 rewrites this file.
- Dockerfiles (`home/dot_local/opt/stacks/omniroute/Dockerfile`, `home/dot_local/opt/stacks/openknowledge/Dockerfile`) are neither built nor linted.
- Compose is checked one file at a time: no cross-stack checks (the Caddy and Uptime Kuma host-port clash on 3001, REL-01, passes), no check that external networks exist or that image tags exist, and absolute `env_file` paths break the check (CI status above).
- Encrypted templates (`home/dot_zshrc.d/encrypted_300-ai-api-keys.zsh.asc`, the stack `encrypted_dot_env.asc` files, …) are never rendered.
- `home/.chezmoiexternals/*.toml.tmpl` render, but nothing fetches or validates the archives.
- `.chezmoiignore.tmpl`: the gate reproduces chezmoi's matching but does not flag dead patterns. The VPS block (`home/.chezmoiignore.tmpl:44-73`) lists source names (`run_once_before_216-install-wm.sh.tmpl`), which match no target (targets are `.chezmoiscripts/linux/216-install-wm.sh`).
- Profiles not simulated: workplace `Itau` (which ignores most targets, `home/.chezmoiignore.tmpl:137-186`), hostnames containing `omarchy`, pure Arch, CachyOS, Ubuntu desktop, Intel macOS, Windows.
- Runtime behavior: rendered scripts never run (D-07), so download URLs, package names, `sudo` flows and systemd units are only exercised on real machines. Container-based `chezmoi apply` is a deferred idea (`01-CONTEXT.md`).
- Error paths in `ci/test-release-helpers.sh` assert stderr text, not return codes. Case 4 (`http-error`) passes although `github_latest_tag` returns 0 after a curl failure (`home/.chezmoitemplates/common/script_release_helpers:157-160`).
- The `require_jq` download fallback (SHA-256 check, Termux `pkg` branch) is untested; case 9 only covers jq already on `PATH`.

## Test Types

**Unit Tests:**
- `ci/test-release-helpers.sh`: hermetic tests of the shell functions in `home/.chezmoitemplates/common/script_release_helpers` (`require_jq`, `github_latest_tag`, `gitlab_latest_tag`). Nine cases: `github-ok`, `token` (the token appears only in the `Authorization` header, never on stdout/stderr), `no-token`, `http-error`, `bad-json`, `null-tag`, `bad-tag`, `gitlab-ok`, `jq-present`. Prints `PASS <n> <name>` / `FAIL <n> <name>: check returned <rc>` and `RELEASE HELPERS OK (cases=9)`.

**Integration Tests:**
- `ci/render.sh gate`: template engine + real data + fixtures + ignore rules + shellcheck, for 5 profiles.
- `ci/check-regressions.sh`: behavior asserted on rendered output (13 checks), for bugs that render fine but do the wrong thing.
- `ci/compose-config.sh`: renders each `compose.yaml.tmpl` under `home/dot_local/opt` with the `vps` profile (13 stacks + Dockge) and runs `config -q` with `--project-directory` set to the stack's work dir. Prints `COMPOSE OK <stack>` / `COMPOSE FAIL <stack>: <error>` and `COMPOSE OK (stacks=14)`.

**Mutation Tests (`ci/self-test.sh`):**
- Each mutation runs in its own `mktemp -d` copy of `.chezmoiroot`, `ci/` and `home/` (encrypted paths pruned); the real tree is never written (T-01-16).

| Mutation | Change in the copy | Must produce |
|----------|-------------------|--------------|
| MUT-A4 | `range .features.ollama.environments` → `.features.ai.ollama.environments` in `linux/504` | `RENDER FAIL [linux-arch] …504-install-ollama.sh.tmpl` |
| MUT-A5 | `.termux.ssh.vps_host` → `.features.ai.omniroute.domain` in `termux.zsh.tmpl` | `RENDER FAIL [termux] home/dot_zshrc.d/termux.zsh.tmpl` |
| MUT-M2 | first composio `$featureEnabled = and` → `:=` in `unix/590` | `FAIL M2-composio` |
| MUT-M4 | inserts `rm -rf "$HOME/.ollama"` in `linux/504` | `FAIL M4` |
| MUT-B7 | `.features.ollama.version` → `.features.ai.ollama.version` in `darwin/504` | `FAIL B7` |
| MUT-SC | appends `sudo usermod -a -G kvm $(whoami)` to `linux/215` (SC2046) | `SHELLCHECK [linux-arch]` |
| MUT-COMPOSE | appends `broken: [` to `redis/compose.yaml.tmpl` | `COMPOSE FAIL redis` |

- Baseline first: five probes (gate on 504, gate on `termux.zsh.tmpl`, `check-regressions.sh`, gate on 215, `compose-config.sh`) must pass on an unmutated copy before any mutation counts (`ci/self-test.sh:188-214`). Each mutation function greps the copy to prove the change applied (`MISSED <id>: a mutação não foi aplicada` otherwise). The script ends with `SELF-TEST OK (mutations=7)`.
- Because the baseline includes `compose-config.sh`, the `templates` job needs docker-compose too and fails whenever the compose check fails.

**E2E Tests:**
- Not used: no `chezmoi apply`, VM or container run. Evidence on the real platform is a green Codeberg run of `.forgejo/workflows/validate.yml`.

## Common Patterns

**Async Testing:**
- Not applicable; every script runs sequentially.

**Error Testing:**
```bash
# ci/test-release-helpers.sh, case 6: output may contain only ERROR lines and must name the cause
run_case "null-tag" '
  export FAKE_CURL_MODE=null-tag
  unset GITHUB_TOKEN
  OUT=$(github_latest_tag acme/tool 2>&1 || true) && \
  [ -z "$(echo "$OUT" | grep -v "ERROR")" ] && \
  echo "$OUT" | grep -qi "Unexpected release tag"
'
```
```bash
# ci/self-test.sh: a probe passes only when the gate fails AND prints the expected line
gate_fails() {
  local copy="$1" expected="$2" only="$3" profile="$4" out rc
  out="$(env SOURCE_ROOT="$copy" CI_PROFILES_DIR="$copy/ci/profiles" \
    bash "$copy/ci/render.sh" gate --only "$only" "$profile" 2>&1)" && rc=0 || rc=$?
  if [ "$rc" -eq 0 ]; then
    echo "gate passou, esperava falha"
    return 1
  fi
  if ! grep -qF "$expected" <<<"$out"; then
    echo "linha esperada ausente: $expected"
    return 1
  fi
}
```
When you add an error-path case, assert the return code as well as the message.

**Adding a regression check:**
1. In `ci/check-regressions.sh`, write `c_<id>()` with `render_or_fail <profile> <file> [json] || return 1` and a grep assertion that prints a reason on failure.
2. Register it with `run <ID> "<description>" c_<id>` and bump `TOTAL`.
3. In `ci/self-test.sh`, add `mut_<id>()` (sed on `"$1/home/…"`, then grep to prove the change applied), `probe_<id>() { regressions_fails "$1" 'FAIL <ID>'; }` and `run_mutation MUT-<ID> mut_<id> probe_<id>`, and bump `MUTATIONS`. If the probe needs a new mechanism, add a baseline entry to the list at `ci/self-test.sh:195-200`.
4. Run `bash ci/check-regressions.sh` and `bash ci/self-test.sh`, and confirm `git status --porcelain` is unchanged.

**Adding data or templates:**
- A new key in `home/.chezmoi.yaml.tmpl` goes into all five `ci/profiles/*.yaml` (`bash ci/render.sh drift`).
- New VPS data under `home/.chezmoidata/vps/` loads in every profile; render the templates that use it with `bash ci/render.sh one vps <file>`.
- A new stack only needs `home/dot_local/opt/stacks/<stack>/compose.yaml.tmpl` (keep `.tmpl`, use a relative `.env`); `ci/compose-config.sh` finds it. Update the "14 stacks" count in the workflow header comment, `ci/compose-config.sh:4` and `docs/convencoes-e-testes.md`.
- A new release-helper behavior gets a `run_case` and, if needed, a new `FAKE_CURL_MODE` in the fake curl heredoc.

**Known quirks of the harness:**
- The `drift=` field of each `PROFILE` line shows the last profile's drift count, because `drift_errors` is reused after the drift loop (`ci/render.sh:259-282`, `:464`). Read the `DRIFT [...]` lines; the exit code is right (it uses `total_drift_failures`).
- `ci/compose-config.sh` counts `stacks=` only for stacks that rendered (`TOTAL` increments after the render, `:83`).
- The self-test baseline collapses multi-line failure reasons into one line (`01-REVIEW.md` WR-01).
- `render.sh one` does not apply `.chezmoiignore.tmpl` and does not run shellcheck; use `gate --only <path> <profile>` for both.

---

*Testing analysis: 2026-12-04*
