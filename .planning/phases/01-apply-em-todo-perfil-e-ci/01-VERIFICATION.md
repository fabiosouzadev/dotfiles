---
phase: 01-apply-em-todo-perfil-e-ci
verified: 2026-12-01T23:25:00Z
status: passed
score: 8/8 must-haves verified
covered_files: [".forgejo/workflows/validate.yml",".planning/phases/01-apply-em-todo-perfil-e-ci/01-01-PLAN.md",".planning/phases/01-apply-em-todo-perfil-e-ci/01-01-SUMMARY.md",".planning/phases/01-apply-em-todo-perfil-e-ci/01-02-PLAN.md",".planning/phases/01-apply-em-todo-perfil-e-ci/01-02-SUMMARY.md",".planning/phases/01-apply-em-todo-perfil-e-ci/01-03-PLAN.md",".planning/phases/01-apply-em-todo-perfil-e-ci/01-03-SUMMARY.md",".planning/phases/01-apply-em-todo-perfil-e-ci/01-04-PLAN.md",".planning/phases/01-apply-em-todo-perfil-e-ci/01-04-SUMMARY.md",".planning/phases/01-apply-em-todo-perfil-e-ci/01-05-PLAN.md",".planning/phases/01-apply-em-todo-perfil-e-ci/01-05-SUMMARY.md",".planning/phases/01-apply-em-todo-perfil-e-ci/01-06-PLAN.md",".planning/phases/01-apply-em-todo-perfil-e-ci/01-06-SUMMARY.md","README.md","ci/bootstrap-tools.sh","ci/check-regressions.sh","ci/compose-config.sh","ci/profiles/linux-arch.yaml","ci/profiles/linux-user.yaml","ci/profiles/macos.yaml","ci/profiles/termux.yaml","ci/profiles/vps.yaml","ci/render.sh","ci/self-test.sh","ci/test-release-helpers.sh","docs/arquitetura.md","docs/convencoes-e-testes.md","docs/estrutura.md","docs/stack-e-integracoes.md","home/.chezmoidata/ollama.yaml","home/.chezmoiignore.tmpl","home/.chezmoiscripts/darwin/run_once_after_504-install-ollama-darwin.sh.tmpl","home/.chezmoiscripts/linux/run_once_after_504-install-ollama.sh.tmpl","home/.chezmoiscripts/linux/run_once_after_554-install-openvpn3.sh.tmpl","home/.chezmoiscripts/linux/run_once_after_655-configure-vpn-instivo.sh.tmpl","home/.chezmoiscripts/linux/run_once_before_103-install-rtl8821ce-driver.sh.tmpl","home/.chezmoiscripts/linux/run_once_before_104-install-cirrus-driver-for-macbook.tmpl","home/.chezmoiscripts/linux/run_once_before_215-install-virtualisation.sh.tmpl","home/.chezmoiscripts/linux/run_once_before_216-install-wm.sh.tmpl","home/.chezmoiscripts/linux/run_onchange_before_202-install-ubuntu-packages.sh.tmpl","home/.chezmoiscripts/termux/run_once_before_099-termux-base-packages.sh.tmpl","home/.chezmoiscripts/unix/run_once_after_528-install-glab.sh.tmpl","home/.chezmoiscripts/unix/run_once_after_529-install-lazygit.sh.tmpl","home/.chezmoiscripts/unix/run_once_after_536-install-atuin.sh.tmpl","home/.chezmoiscripts/unix/run_once_after_590-install-ai-tools.sh.tmpl","home/.chezmoitemplates/common/script_release_helpers","home/.chezmoitemplates/linux/script_arch_based_only","home/.chezmoitemplates/workplace/script_is_instivo","home/dot_zshrc.d/termux.zsh.tmpl"]
covered_digest: "v4:sha256:2e5fdc3e25acde0e5724980b477e60816abcf49e732c9e7bb6a1d3bc469e0984"
behavior_unverified: 0
overrides_applied: 0
---

# Phase 01: Apply em todo perfil e CI Verification Report

**Phase Goal:** `chezmoi apply` renderiza e executa sem erro em todo perfil suportado (Linux root e user, VPS, macOS, Termux), e qualquer regressão de template ou script é barrada automaticamente a cada push.
**Verified:** 2026-12-01T23:25:00Z
**Status:** passed
**Re-verification:** No — initial verification

## Goal Achievement

### Observable Truths

| #   | Truth   | Status     | Evidence       |
| --- | ------- | ---------- | -------------- |
| 1   | Ollama root-mode installer and termux.zsh.tmpl render without missing-key errors, and a pinned Ollama version renders the macOS installer (SC1) | ✓ VERIFIED | `bash ci/render.sh gate` → `GATE OK`, 5 clean PROFILE lines, 0 render failures; `check-regressions.sh` B7: `OLLAMA_VERSION="v0.40.18"` renders |
| 2   | Composio and multiplexer tools install when enabled, and user-mode Ollama reinstall preserves `~/.ollama/models` and the identity key (SC2) | ✓ VERIFIED | `check-regressions.sh` M2-composio, M2-multiplexer, M2-off, M4 all PASS; M4 asserts only `bin/ollama` and `lib/ollama` are removed |
| 3   | `script_is_instivo` is documented in place as legacy that never passes, and `script_arch_based_only`'s pure-Arch exclusion is documented (SC3) | ✓ VERIFIED | guard headers contain `LEGADO` and `multilib`; render loops byte-identical to HEAD (`100`, `1110`) |
| 4   | Ollama, lazygit, atuin and glab discover versions without fragile grep/sed and abort with a clear message; glab installs on macOS (SC4) | ✓ VERIFIED | REL04-lazygit/atuin/glab/ollama checks PASS; `ci/test-release-helpers.sh` → `RELEASE HELPERS OK (cases=9)` incl. error paths |
| 5   | Every push to main triggers a CI run that renders all profile families, runs shellcheck and compose config, and fails when A4/A5 come back (SC5) | ✓ VERIFIED | Codeberg run 22 on `6678b9a`: `templates` success, `compose` success (first green run); `ci/self-test.sh` → `SELF-TEST OK (mutations=7)` incl. MUT-A4/MUT-A5 |
| 6   | No `encrypted_*` file is read or copied by CI; the coderabbit auth file is untouched (D-09) | ✓ VERIFIED | self-test prunes `*/encrypted_*` and aborts exit 2 on violation; `git diff --quiet HEAD -- home/private_dot_coderabbit`; render.sh stubs `decrypt` |
| 7   | The self-test never mutates the real working tree (T-01-16) | ✓ VERIFIED | `git status --porcelain` identical before/after `ci/self-test.sh`; mutations apply only in `mktemp -d` copies |
| 8   | REQUIREMENTS.md APPLY-06 and ROADMAP criterion 3 carry the D-01/D-02 wording (D-02) | ✓ VERIFIED | `grep 'fica desativado como legado'` == 1; `grep 'legado que nunca passa'` == 1 |

**Score:** 8/8 truths verified (0 present, behavior-unverified)

## Requirements Coverage

| ID | Plans | Status |
|----|-------|--------|
| APPLY-01 (A4 Ollama root) | 01-02, 01-05 | covered — fixed, regression check A4, mutation MUT-A4 |
| APPLY-02 (A5 termux) | 01-03, 01-05 | covered — fixed, check A5, mutation MUT-A5 |
| APPLY-03 (M2 composio/multiplexer) | 01-03, 01-05 | covered — fixed, checks M2-* |
| APPLY-04 (M4 user-mode reinstall) | 01-02, 01-05 | covered — fixed, check M4, mutation MUT-M4 |
| APPLY-05 (B7 pinned macOS version) | 01-02, 01-05 | covered — fixed, check B7, mutation MUT-B7 |
| APPLY-06 (guards documented) | 01-04 | covered — D-01/D-02 wording + guard headers |
| REL-04 (version discovery) | 01-02, 01-05 | covered — helper + 9 hermetic cases + 4 checks |
| REL-05 (CI green) | 01-01…01-06 | covered — Codeberg run 22 green |

## Anti-Pattern Scan

No `TBD`/`FIXME`/`XXX` markers in phase-modified files. No secrets, keys or credentials in the workflow or CI scripts (grep clean; `GITHUB_TOKEN` appears only as the helper's optional Authorization header).

## Verification Methods

- `bash ci/render.sh gate` (5 profiles) — executed, green
- `bash ci/check-regressions.sh` (13 checks) — executed, green
- `bash ci/test-release-helpers.sh` (9 cases) — executed, green
- `bash ci/self-test.sh` (7 mutations) — executed, green
- `bash ci/compose-config.sh` (14 stacks) — executed, green
- Codeberg API `/actions/tasks`: run 22, `head_sha` 6678b9a == HEAD, both jobs `success`

---

*Verified: 2026-12-01*
*Verifier: gsd-verifier (inline — no subagent profile on this runtime)*