---
last_mapped_commit: ab483ce027207e84d14b08cbf8c1d2e505e6e81c
last_mapped_at: 2026-12-10
---
# Testing Patterns

**Analysis Date:** 2026-12-10

> **Current state: the working tree has no automated tests, no CI workflow, no lint config and no git hook.**
> - HEAD is `ab483ce` (2026-12-09, subject `chore: add personal memories`). That commit deleted `.forgejo/workflows/validate.yml`, the whole `ci/` directory (6 scripts + 5 fixtures), `AGENTS.md` and `.planning/` (49 files changed, 10,096 lines deleted). Its only other change was a 10-line edit to `home/AppData/Roaming/devin/mcp_config.json.tmpl`.
> - The harness is still intact in git at `ab483ce^` (= `ce9a25a`). It is described below as the repo's test design.
> - These docs still describe the harness as present: `README.md:218,221`, section 6 of `docs/convencoes-e-testes.md`, and `docs/estrutura.md:16-17`.
> - Restore command (not run by this analysis): `git checkout ab483ce^ -- .forgejo ci`.

## Test Framework

**Runner:**
- **Working tree:** none. Validation is done by hand with chezmoi's own commands.
- **Harness at `ab483ce^`:** plain Bash scripts under `set -euo pipefail`; no bats or shunit.
  - `ci/bootstrap-tools.sh` installs pinned tools into `CI_TOOLS_DIR` (default `${TMPDIR:-/tmp}/dotfiles-ci-tools`), each verified by SHA-256: chezmoi 2.74.2, shellcheck 0.11.0, jq 1.8.2, docker-compose 5.8.0.
  - Supported hosts are Linux and Git Bash/MSYS. On Windows the bootstrap downloads `shellcheck.exe` and `jq.exe`, requires `chezmoi` on PATH, and uses `docker compose`.
- **Config:** `.forgejo/workflows/validate.yml`; fixtures in `ci/profiles/{linux-arch,linux-user,vps,macos,termux}.yaml` (both at `ab483ce^`).
- **This workstation** (Windows 11 + Git Bash, checked 2026-12-10): `chezmoi` v2.73.3 and Docker are on PATH; `shellcheck` and `jq` are not, so run `bash ci/bootstrap-tools.sh` before the harness.

**Assertion Library:**
- None. Assertions are `grep` checks on rendered text plus exit codes:
  - `grep -qxF` for an exact line
  - `grep -qF` for a substring
  - `! grep -qF` for absence
  - `grep -qE` for a forbidden pattern
- Each check prints one line: `PASS <id>: <description>` or `FAIL <id>: <reason>`.

**Run Commands:**

```bash
# Available now: manual, read-only
chezmoi execute-template < home/<path>.tmpl        # render one template with this machine's data
echo '{{ .settings.profile }} {{ .settings.osid }}' | chezmoi execute-template   # probe one expression
chezmoi data                                       # settings/dirs/features as chezmoi computes them
chezmoi diff                                       # what apply would change
chezmoi apply --dry-run --verbose                  # full simulation (templates + script selection), writes nothing
chezmoi verify                                     # non-zero exit if any target differs from the source state
chezmoi doctor                                     # binary, config and GPG sanity

# Harness, after: git checkout ab483ce^ -- .forgejo ci
bash ci/bootstrap-tools.sh                         # pinned tools into $CI_TOOLS_DIR
bash ci/render.sh gate                             # all 5 profiles: render + shellcheck + fixture drift
bash ci/render.sh gate linux-arch                  # one profile
bash ci/render.sh gate --only home/.chezmoiscripts/unix linux-arch   # filter candidates by path substring
bash ci/render.sh gate --list                      # also print "RENDERED [profile] path" per file
bash ci/render.sh one vps home/dot_local/opt/stacks/hermes/compose.yaml.tmpl
bash ci/render.sh one macos home/.chezmoiscripts/darwin/run_once_after_504-install-ollama-darwin.sh.tmpl '{"features":{"ollama":{"install":true}}}'
bash ci/render.sh drift                            # fixture keys vs home/.chezmoi.yaml.tmpl
bash ci/check-regressions.sh                       # 13 behavioural render checks
bash ci/test-release-helpers.sh                    # 9 hermetic cases for common/script_release_helpers
bash ci/self-test.sh                               # 7 mutations must turn the checks red
bash ci/compose-config.sh                          # docker compose config -q on the 14 compose files
```

- There is no watch mode and no coverage command.
- `chezmoi diff`, `chezmoi verify` and `chezmoi apply --dry-run` evaluate `decrypt`, so they need the GPG private key. On a machine without it, render only templates that don't call `decrypt`, or use the harness, which stubs `decrypt`.
- On Windows (Git Bash) the full harness gate takes several minutes (`docs/convencoes-e-testes.md:201`).

## Test File Organization

**Location:**
- **Working tree:** no test files anywhere (no `*.bats`, `*_test.sh`, `test_*.sh`, `ci/`, `tests/`).
- **Harness:** a separate top-level `ci/` plus `.forgejo/workflows/`, outside `home/`, so nothing is applied to `$HOME`. Tests never sit next to the templates they cover; they reference them by repo-relative path (`home/.chezmoiscripts/...`).

**Naming:**
- Scripts: `ci/<verb>-<object>.sh` (`check-regressions.sh`, `compose-config.sh`, `test-release-helpers.sh`, `bootstrap-tools.sh`), plus `ci/render.sh` and `ci/self-test.sh`.
- Fixtures: `ci/profiles/<machine-class>.yaml`.
- Inside the scripts:
  - checks are `c_<id>` (`c_a4`, `c_m2_composio`, `c_rel04_glab`), registered with `run <ID> "<description>" c_<id>`
  - mutations are `mut_<id>`, probes `probe_<id>`
  - unit cases are `run_case "<name>" '<snippet>'`
- IDs reuse the bug IDs from `docs/pontos-de-atencao.md` (`A4`, `A5`, `M2`, `M4`, `B7`) and requirement IDs (`HW-103`, `HW-104`, `REL-04`).

**Structure:**

```text
.forgejo/workflows/validate.yml   # jobs: templates (15 min) + compose (5 min); runs-on: codeberg-small
ci/
├── bootstrap-tools.sh            # pinned chezmoi/shellcheck/jq/docker-compose, SHA-256 verified
├── render.sh                     # subcommands: base-config | one | gate | drift
├── check-regressions.sh          # 13 assertions on rendered output
├── test-release-helpers.sh       # 9 cases with a fake curl
├── self-test.sh                  # 7 mutations on throwaway copies
├── compose-config.sh             # docker compose config -q per stack
└── profiles/
    ├── linux-arch.yaml           # EndeavourOS desktop (osid linux-endeavouros), ollama root mode
    ├── linux-user.yaml           # Zup WSL laptop: managed, workplace Zup, ollama user mode
    ├── vps.yaml                  # Oracle Cloud Ubuntu 24.04 arm64, profile vps
    ├── macos.yaml                # Apple Silicon, rendered on the Linux runner
    └── termux.yaml               # Android (os "android", termux true)
```

## Test Structure

**Suite Organization:**

Abridged from `ab483ce^:ci/check-regressions.sh`:

```bash
TOTAL=13
PASSED=0
FAILED=0

# render PROFILE FILE [OVERRIDE_JSON] — guarda a saída em RENDER_OUT.
#   (calls: bash "$CI_DIR/render.sh" one "$profile" "$SOURCE_ROOT/$file" ["$json"])

# run ID DESCRIPTION FUNCTION — imprime PASS/FAIL e acumula o contador.
run() {
  local id="$1"
  local desc="$2"
  shift 2
  local reason
  if reason="$("$@" 2>&1)"; then
    echo "PASS $id: $desc"
    PASSED=$((PASSED + 1))
  else
    [ -n "$reason" ] || reason="check falhou"
    echo "FAIL $id: $reason"
    FAILED=$((FAILED + 1))
  fi
}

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
# … 12 more run lines …

if [ "$FAILED" -gt 0 ]; then
  echo "REGRESSIONS FAILED (failed=$FAILED of $TOTAL)"
  exit 1
fi
echo "REGRESSIONS OK (checks=$TOTAL)"
```

The 13 checks:

| ID | Profile (+ override JSON) | Template | Asserts |
|---|---|---|---|
| A4 | linux-arch | `linux/run_once_after_504-install-ollama.sh.tmpl` | line `Environment=OLLAMA_HOST=127.0.0.1:11434` (root-mode systemd override renders) |
| A5 | termux | `home/dot_zshrc.d/termux.zsh.tmpl` | renders and defines `qr-ssh()` |
| M2-composio | linux-arch | `unix/run_once_after_590-install-ai-tools.sh.tmpl` | `Installing composio (Curl)` |
| M2-multiplexer | linux-arch | same | `Installing herdr (Curl)` |
| M2-off | linux-arch + `{"features":{"hermes":{"composio":{"enabled":false}}}}` | same | no `Installing composio` |
| M4 | linux-user | `linux/run_once_after_504-install-ollama.sh.tmpl` | keeps `rm -f "$INSTALL_DIR/bin/ollama"`, never `rm -rf ~/.ollama` |
| B7 | macos + `{"features":{"ollama":{"install":true,"version":"v0.40.18"}}}` | `darwin/run_once_after_504-install-ollama-darwin.sh.tmpl` | `OLLAMA_VERSION="v0.40.18"` |
| HW-103 | linux-arch + `{"features":{"rtl8821ce":{"install":true}}}` | `linux/run_once_before_103-install-rtl8821ce-driver.sh.tmpl` | `rtl8821ce-dkms-git` |
| HW-104 | linux-arch + `{"settings":{"linuxonmac":true}}` | `linux/run_once_before_104-install-cirrus-driver-for-macbook.tmpl` | `linux-headers` |
| REL04-lazygit | linux-arch | `unix/run_once_after_529-install-lazygit.sh.tmpl` | `github_latest_tag jesseduffield/lazygit`, no pipe to `grep`/`sed` |
| REL04-atuin | linux-arch | `unix/run_once_after_536-install-atuin.sh.tmpl` | `github_latest_tag atuinsh/atuin`, no pipe to `grep`/`sed` |
| REL04-glab | linux-user | `unix/run_once_after_528-install-glab.sh.tmpl` | `gitlab_latest_tag 34675721`, `GLAB_OS="darwin"`, no `grep -P` |
| REL04-ollama | linux-user; macos + `{"features":{"ollama":{"install":true}}}` | linux/504 and darwin/504 | `github_latest_tag ollama/ollama` in both |

(Template paths are relative to `home/.chezmoiscripts/` unless shown in full.)

**Patterns:**
- **Setup:** render one base config from `home/.chezmoi.yaml.tmpl` and reuse it through `CI_BASE_CONFIG`:
  `CHEZMOI_SKIP_SHELL_PROBES=1 chezmoi --persistent-state "$state" --source "$SOURCE_ROOT" execute-template --init --stdinisatty=false < home/.chezmoi.yaml.tmpl`
- **Isolate every render** from the user's chezmoi state:
  `--config "$base" --persistent-state "$work/state.boltdb" --cache "$work/cache" --source "$SOURCE_ROOT" --destination "$work/dest" --no-tty --override-data-file "ci/profiles/<profile>.yaml" [--override-data '<json>']`
- **Teardown:** `work=$(mktemp -d)` plus `trap 'rm -rf "${work:-}"' EXIT`. Use `${work:-}` because the trap fires after the function's `local` has gone out of scope, and `set -u` would abort.
- **CRLF safety:** pipe every input and output through `tr -d '\r'` (Windows checkouts, native chezmoi).
- **Windows:** use an empty `{}` config file instead of `/dev/null`; native chezmoi rejects `//./nul`.
- **Exit codes:** `0` pass, `1` check failures, `2` usage error or secret-safety violation (`D-09`).
- **Greppable output:**
  - `RENDER FAIL [<profile>] <path>: <first stderr line>`
  - `SHELLCHECK [<profile>] <path>: <gcc-format finding>`
  - `DRIFT [<profile>] missing <section>.<key>`
  - `PROFILE <p>: rendered=N render_failures=N shellchecked=N shellcheck_failures=N drift=N`
  - `GATE OK` / `GATE FAILED`
  - `REGRESSIONS OK (checks=13)`, `RELEASE HELPERS OK (cases=9)`, `SELF-TEST OK (mutations=7)`
  - `COMPOSE OK <stack>`, `COMPOSE FAIL <stack>: <error>`, `COMPOSE OK (stacks=N)`
- **Capture tool output before testing it** under `pipefail`: `sc_out=$("$SHELLCHECK" --shell=bash --severity=warning --format=gcc "$rendered_file" 2>&1 || true)`, then `[ -n "$sc_out" ]`. The comment in `ab483ce^:ci/render.sh` explains that `! shellcheck | grep -q .` was always true under `pipefail`, which blinded the gate.
- **Every check prints a one-line reason on failure** (`echo "<what is missing>"; return 1`). `run` reports that reason.

## Mocking

**Framework:** None. Mocking is done with PATH shims, chezmoi data overrides and `sed` stubs on temporary copies.

**Patterns:**
1. **Machine identity:** fixture files go in with `--override-data-file ci/profiles/<p>.yaml`; per-check deltas go in as JSON with `--override-data`.
2. **Secrets:** `decrypt` is replaced on a temporary copy, and the run aborts if any `decrypt` survives:

```bash
sed -i -E 's/(joinPath[^|}]*[|][[:space:]]*include|include[[:space:]]+[^|}]+)[[:space:]]*[|][[:space:]]*decrypt/"ci-placeholder-secret"/g' "$stubbed"
if grep -qw decrypt "$stubbed"; then
  echo "ERROR: D-09: decrypt survived stubbing in $rel_source" >&2
  exit 2
fi
```

   Candidate discovery prunes `*/encrypted_*` and exits 2 if any candidate path still contains `encrypted_`.
3. **Network:** a fake `curl` goes first on PATH and logs its arguments (abridged from `ab483ce^:ci/test-release-helpers.sh`):

```bash
cat > "$FAKE_CURL" <<'FAKE_CURL_EOF'
#!/usr/bin/env bash
for arg in "$@"; do
  echo "$arg" >> "${FAKE_CURL_LOG:-/dev/null}"
done
MODE="${FAKE_CURL_MODE:-github-ok}"
case "$MODE" in
  github-ok)  echo '{"tag_name":"v1.2.3"}'; exit 0 ;;
  gitlab-ok)  echo '{"tag_name":"v1.132.0"}'; exit 0 ;;
  http-error) exit 22 ;;
  bad-json)   echo '<html>'; exit 0 ;;
  null-tag)   echo '{"tag_name":null}'; exit 0 ;;
  bad-tag)    echo '{"tag_name":"latest"}'; exit 0 ;;
esac
FAKE_CURL_EOF
chmod +x "$FAKE_CURL"
export PATH="$WORK/bin:$PATH"
```

   Header assertions read `FAKE_CURL_LOG`: an `Authorization: Bearer …` argument appears only when `GITHUB_TOKEN` is set, and the token never appears in stdout or stderr.
4. **Partials as shell libraries:** tests `source` `home/.chezmoitemplates/common/script_helper` plus `common/script_release_helpers`, after stripping the Go doc comment, which is not valid bash: `tr -d '\r' < …/script_release_helpers | sed '/^{{\/\*/,/^\*\/}}/d'`.
5. **Docker:** `docker compose config -q` needs no daemon. Each rendered stack gets an empty `.env`, because the real `encrypted_dot_env.asc` is never read. `WARN` lines about missing variables are filtered out.

**What to Mock:**
- Host and OS detection (fixtures instead of shell probes).
- Everything behind `decrypt`.
- Release APIs (`curl`).
- `.env` contents.

**What NOT to Mock:**
- **chezmoi's renderer:** use the real pinned binary against the real `home/` source.
- **`home/.chezmoiignore.tmpl`:** render it per profile and map candidates with `chezmoi target-path`. Negated patterns are rejected with exit 2.
- **The checkers themselves:** `shellcheck` and the `docker compose` config parser.
- Never execute rendered scripts and never run `chezmoi apply` in tests (`D-07`).

## Fixtures and Factories

**Test Data:**

Abridged from `ab483ce^:ci/profiles/vps.yaml` (the full file lists every key):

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
  kernel: {osrelease: 6.8.0-1015-oracle}
settings:
  vps: true
  headless: true
  ssh: true
  wsl: false
  termux: false
  osid: linux-ubuntu
  ismanaged: false
  profile: vps
  workplace: ""
  # … every other settings.* key
dirs:
  local: /home/ubuntu/.local
  bin: /home/ubuntu/.local/bin
  # … src, workspaces.*
features:
  sudo: {enabled: true}
  systemd: {enabled: true}
  runtime: {background_services: true}
  i3: {enabled: false}
  niri: {enabled: false}
  ollama: {install: false, mode: root}
  # … kernels, rtl8821ce
gpg:
  program: /usr/bin/gpg
```

Per-check overrides are inline JSON: `'{"features":{"ollama":{"install":true,"version":"v0.40.18"}}}'`, `'{"settings":{"linuxonmac":true}}'`.

**Location:**
- `ci/profiles/*.yaml` at `ab483ce^`.
- Each fixture carries a `chezmoi:` block (`os`, `arch`, `hostname`, `username`, `homeDir`, `osRelease`, `kernel`) plus every key of `settings`, `dirs`, `features` and `gpg` that `home/.chezmoi.yaml.tmpl` computes. A new key there must be added to all five fixtures; `bash ci/render.sh drift` (also run inside `gate`) reports `DRIFT [<profile>] missing <section>.<key>`.
- `.chezmoidata` keys need no fixture entries, because they are loaded from the source directory.
- `home/.chezmoi.yaml.tmpl` has not changed since `12b3334` (2026-12-01, the commit that recorded the first green Codeberg run), so the fixtures still match its keys.
- There is no fixture for Windows, for the Itau workplace, or for the Omarchy hostname.

## Coverage

**Requirements:** None enforced, and there is no coverage tooling.

**View Coverage:**

```bash
bash ci/render.sh gate --list    # prints "RENDERED [<profile>] <path>" for every file rendered per profile
```

What the harness covers:
- **Rendering:** every non-encrypted `home/**/*.tmpl` except `home/.chezmoitemplates/` and `home/.chezmoidata/` (exercised through the files that include them) and `home/.chezmoi.yaml.tmpl` / `home/.chezmoiignore.tmpl` (rendered as the base config and the ignore list). Candidates are filtered by each profile's rendered ignore list; externals are always rendered.
- **Shellcheck:** rendered targets under `.chezmoiscripts/` (except `*.ps1`) and any `*.sh` target, e.g. `.screenlayout/monitor.sh`.
- **Compose:** all 14 `compose.yaml.tmpl` files under `home/dot_local/opt/` (13 stacks + Dockge).
- **Unit tests:** the `require_jq`, `github_latest_tag` and `gitlab_latest_tag` helpers.

Gaps:
- **Working tree:** nothing runs automatically. Every template change reaches machines unvalidated until the harness is restored or rewritten.
- **PowerShell and Windows targets:** `home/.chezmoiscripts/windows/*.ps1.tmpl` and every `AppData/**` target, including `home/AppData/Roaming/devin/mcp_config.json.tmpl`, are never rendered. There is no Windows fixture, `windows/` is ignored on all five profiles, and `.ps1` is excluded from shellcheck. The Itau branches of `home/private_dot_config/git/config.tmpl` and `home/.chezmoiignore.tmpl` are not exercised either.
- **Zsh modules:** rendered but not linted, because `.zshrc.d/*.zsh` targets don't match the shellcheck filter.
- **Non-template executables are neither rendered nor linted:**
  - `home/dot_local/bin/executable_hermes-sync`
  - `home/dot_local/bin/executable_omniroute-sync` (1671 lines)
  - `home/dot_screenlayout/executable_i3_detect_displays.sh`
  - `home/private_dot_config/i3/scripts/executable_literal_empty_workspace`
  - `home/dot_local/opt/stacks/openknowledge/entrypoint.sh`
  - `home/dot_local/opt/stacks/postgres/init-databases.sh`
- **Static analysis only:** no rendered script is executed, so idempotency and network installers are unverified.
- **Unvalidated changes:** 28 files under `home/` changed after `12b3334`, including `home/dot_hermes/config.yaml.tmpl`, the compose files for dockge/hermes/omniroute/openwebui/postgres/synapse, `home/dot_local/opt/stacks/caddy/Caddyfile.tmpl`, Synapse `homeserver.yaml.tmpl`, the Firefox `user.js.tmpl` files and `home/.chezmoiignore.tmpl`. The repository records no CI result for them. Run the full gate after restoring the harness.

## Test Types

**Unit Tests:**
- `ci/test-release-helpers.sh`: 9 hermetic cases for `common/script_release_helpers`:
  - `github-ok`
  - `token`: the token goes only in the header, never in output
  - `no-token`
  - `http-error`: the message mentions `GITHUB_TOKEN`
  - `bad-json`, `null-tag`, `bad-tag`
  - `gitlab-ok`, `jq-present`
- Each case runs in a subshell with `set +e`, via `run_case "<name>" '<shell snippet>'`.

**Integration Tests:**
- **Render gate** (`ci/render.sh gate`): template + ignore + data integration per machine profile, plus shellcheck at warning severity and fixture drift.
- **Behavioural regressions** (`ci/check-regressions.sh`): the 13 assertions above, covering fixed behaviour that renders without error and so is invisible to the gate.
- **Compose validation** (`ci/compose-config.sh`): renders each `compose.yaml.tmpl` with the `vps` profile, then runs `docker compose -f <rendered> --project-directory <stack dir> config -q`.
- **Mutation self-test** (`ci/self-test.sh`): proves the checks can fail.
  - Baseline probes must pass on an unmodified copy first.
  - Then each of 7 mutations must be `CAUGHT`: `MUT-A4`, `MUT-A5`, `MUT-M2`, `MUT-M4`, `MUT-B7`, `MUT-SC` (an unquoted `$(whoami)`, SC2046) and `MUT-COMPOSE` (broken YAML in the redis stack).
  - Copies are built in `mktemp -d` from `.chezmoiroot`, `ci/` and `home/` with `find … -path '*/encrypted_*' -prune -o -type f -print0 | xargs -0 cp --parents`. The real tree is never modified.

**E2E Tests:**
- Not used: there is no container or VM `chezmoi apply`.
- The manual equivalent is `chezmoi apply --dry-run --verbose` on the target machine. Distrobox and Lima count as containers, so `settings.headless` is true there.

**Runtime self-checks shipped with the tools:**
- **Sync CLI doctors:** `hermes-sync status|doctor` (`home/dot_local/bin/executable_hermes-sync:245-299`) and `omniroute-sync status|doctor` (`home/dot_local/bin/executable_omniroute-sync:1058-1136`, `run_status` from `:1457`).
  - Limitation: both doctors look under `home/private_dot_hermes` / `home/private_dot_omniroute`, which do not exist. The state actually lives in `home/dot_hermes/` and `home/dot_local/opt/stacks/omniroute/`.
  - In addition, `omniroute-sync`'s `source_root` keeps chezmoi's `/home` source suffix (`:228-230`), while `hermes-sync` strips it (`:62-64`).
  - As a result both report success without checking anything.
- **`omniroute-sync pull`:** runs `check_db_files`, SQLite `PRAGMA integrity_check` (`:597-617`) and `wait_for_health` on the container healthcheck (`:254-292`), and rolls back to the pre-restore database on failure (`:1346-1389`).
- **Installer verification steps:** installers end by verifying the result (`command -v <tool>` → `success`, otherwise `error` + `exit 1`), e.g. `home/.chezmoiscripts/unix/run_once_after_529-install-lazygit.sh.tmpl:63-69`. `mise doctor` runs in `home/.chezmoiscripts/unix/run_once_after_503-install-mise.sh.tmpl:53-54`, and `tailscale status` is checked in `home/.chezmoiscripts/unix/run_once_after_556-configure-tailscale.sh.tmpl:39-45`.

## Common Patterns

**Async Testing:**
- Not applicable. The closest pattern is bounded polling of a container healthcheck (`home/dot_local/bin/executable_omniroute-sync:254-292`, abridged):

```bash
while [ "$elapsed" -lt "$HEALTH_TIMEOUT_SECONDS" ]; do
  status="$(container_health_status)"
  case "$status" in
    healthy)   echo "✅ OmniRoute está saudável."; return 0 ;;
    unhealthy) echo "❌ OmniRoute reportou healthcheck: unhealthy"; return 1 ;;
    *)         sleep 5; elapsed=$((elapsed + 5)) ;;
  esac
done
```

**Error Testing:**

```bash
# ab483ce^:ci/test-release-helpers.sh, case 6: output holds only ERROR lines and names the cause
run_case "null-tag" '
  export FAKE_CURL_MODE=null-tag
  unset GITHUB_TOKEN
  OUT=$(github_latest_tag acme/tool 2>&1 || true) && \
  [ -z "$(echo "$OUT" | grep -v "ERROR")" ] && \
  echo "$OUT" | grep -qi "Unexpected release tag"
'

# ab483ce^:ci/self-test.sh: the mutation must apply, and the probe passes only when the gate FAILS with the expected line
mut_a4() {
  local f="$1/home/.chezmoiscripts/linux/run_once_after_504-install-ollama.sh.tmpl"
  sed -i 's/range \.features\.ollama\.environments/range .features.ai.ollama.environments/' "$f"
  grep -qF 'range .features.ai.ollama.environments' "$f"
}
probe_a4() {
  gate_fails "$1" 'RENDER FAIL [linux-arch] home/.chezmoiscripts/linux/run_once_after_504-install-ollama.sh.tmpl' \
    home/.chezmoiscripts/linux/run_once_after_504 linux-arch
}
run_mutation MUT-A4 mut_a4 probe_a4
```

**Adding a regression check** (harness restored):
1. In `ci/check-regressions.sh`, add `c_<id>()`: call `render_or_fail <profile> <home/... path> ['<override json>']`, then assert with `grep -qxF` / `grep -qF` / `! grep -qF` on `$RENDER_OUT`, echoing a one-line reason on failure.
2. Register it with `run <ID> "<description>" c_<id>` and bump `TOTAL`.
3. In `ci/self-test.sh`, add `mut_<id>` (a `sed` on the copy, then a `grep` proving it applied) and `probe_<id>` (`regressions_fails "$1" 'FAIL <ID>'` or `gate_fails …`). Call `run_mutation`, then bump `MUTATIONS`.
4. Run `bash ci/check-regressions.sh && bash ci/self-test.sh`.

## CI Pipeline

- **Working tree:** none. `.forgejo/`, `.github/` and `.woodpecker*` are all absent.
- **Recoverable workflow** `ab483ce^:.forgejo/workflows/validate.yml` (Forgejo Actions on Codeberg, remote `codeberg.org/fabiosouzadev/dotfiles`):
  - **Triggers:** `push` to `main`, and `workflow_dispatch`.
  - **Concurrency:** `concurrency: group: validate-${{ github.ref }}`, `cancel-in-progress: true`.
  - **Env:** `CI_FORCE_PINNED: "1"`, `CI_TOOLS_DIR: /tmp/dotfiles-ci-tools`.
  - **Job `templates`** (`runs-on: codeberg-small`, 15 min): `uses: https://data.forgejo.org/actions/checkout@<commit SHA>  # v4.4.0` → `bash ci/bootstrap-tools.sh` → `bash ci/render.sh gate` → `bash ci/check-regressions.sh` → `bash ci/test-release-helpers.sh` → `bash ci/self-test.sh`.
  - **Job `compose`** (`codeberg-small`, 5 min): checkout → `bash ci/bootstrap-tools.sh` → `bash ci/compose-config.sh`.
  - **Secrets:** none. There is no GPG key in CI, and macOS is simulated on the Linux runner.
  - **Self-hosted fallback** ("Plano B", for when `codeberg-small` is unavailable): `docs/convencoes-e-testes.md:251-265`.
- **To restore:**
  1. Run `git checkout ab483ce^ -- .forgejo ci` (add `AGENTS.md` if wanted).
  2. Confirm Actions are enabled in the Codeberg repository settings.
  3. Run `bash ci/bootstrap-tools.sh && bash ci/render.sh gate` locally before pushing.

## Pre-Commit Validation (without the harness)

1. **Render the changed template:** `chezmoi execute-template < home/<path>.tmpl`. This catches syntax errors, missing keys (`missingkey=error`) and whitespace problems. A script that does not apply to the current machine must render `exit 0` right after the shebang.
2. **Syntax-check rendered bash:** pipe the output through `bash -n`. Run `shellcheck --shell=bash --severity=warning -` if it is installed.
3. **Compose:** render to a temp directory, add an empty `.env`, then run `docker compose -f <file> config -q`. The external `edge-network` only matters for `up`.
4. **Simulate other profiles:** `CHEZMOI_PROFILE=vps CHEZMOI_VPS=1 chezmoi apply --dry-run --verbose`, or `CHEZMOI_FORCE_HEADLESS=1 chezmoi diff`. Limits:
   - `osid`, `workplace` and the OS always come from the real host.
   - `CHEZMOI_VPS` is read only on Linux (`home/.chezmoi.yaml.tmpl:114-124`).
   - `CHEZMOI_PROFILE=vps` alone changes `settings.profile` but not `settings.vps`, which is what the VPS guards check.
5. **Preview:** `chezmoi diff`, then `chezmoi apply --dry-run --verbose`.
6. **Re-running a `run_once_` script** requires `chezmoi state delete-bucket --bucket=scriptState`. This mutates chezmoi state, so it is not a read-only step.
7. **Line endings:** `git ls-files --eol <file>` must show `w/lf`.

## Secret-Safe Testing Rules

- **Never render a `decrypt`-ing template into logs, CI output or shared files.** `chezmoi execute-template`, `chezmoi cat` and `chezmoi diff` print decrypted values for those files (the templates are listed under "Secrets" in `CONVENTIONS.md`).
- **In automation, stub `decrypt`** with the harness `sed` and abort if it survives.
- **Tests never read, copy, decrypt or modify `encrypted_*` files.** Prune them from any scratch copy (`find … -path '*/encrypted_*' -prune`).
- **Use obviously fake tokens in test data,** and assert that tokens appear only in request headers (via the fake-curl log), never in stdout or stderr.

---

*Testing analysis: 2026-12-10*
