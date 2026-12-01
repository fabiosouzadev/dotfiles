---
phase: 01-apply-em-todo-perfil-e-ci
plan: 04
subsystem: docs
tags: [guards, instivo, arch, docs, ci-docs]

# Dependency graph
requires:
  - phase: 01-apply-em-todo-perfil-e-ci
    provides: ci/render.sh, ci/profiles fixtures, and the 01-02/01-03 template fixes this plan documents
provides:
  - legacy Instivo guard documented in place, behavior byte-identical
  - script_arch_based_only pure-Arch exclusion documented in place
  - coderabbit installer removed, encrypted auth untouched
  - docs/convencoes-e-testes.md CI + Plan B sections
  - APPLY-06 and ROADMAP criterion 3 reworded per D-01/D-02
affects: [phase-02, docs, ci]

actuals:
  tokens: 6629
  tasks: 3
  commits: 3

tech-stack:
  added: []
  patterns:
    - "Guard intent documented in a Go-template comment block that renders nothing"

key-files:
  created: []
  modified:
    - home/.chezmoitemplates/workplace/script_is_instivo
    - home/.chezmoitemplates/linux/script_arch_based_only
    - home/.chezmoiscripts/linux/run_once_after_554-install-openvpn3.sh.tmpl
    - home/.chezmoiscripts/linux/run_once_after_655-configure-vpn-instivo.sh.tmpl
    - home/.chezmoiignore.tmpl
    - ci/render.sh
    - docs/arquitetura.md
    - docs/stack-e-integracoes.md
    - docs/convencoes-e-testes.md
    - docs/estrutura.md
    - README.md
    - .planning/REQUIREMENTS.md
    - .planning/ROADMAP.md

key-decisions:
  - "Pure Arch stays excluded from script_arch_based_only; the reasons (multilib, AUR helper) live in the guard header instead of a new data key"
  - "Instivo scripts stay in the repository, marked legacy, never deleted (D-01)"
  - "The Windows drift bug in ci/render.sh gate was fixed rather than worked around, because the plan's own verification depends on GATE OK"

patterns-established:
  - "Guard documentation: a {{- /* ... */ -}} block above the logic lines, pt-BR, renders nothing"

requirements-completed: [APPLY-06, REL-05]

coverage:
  - id: D1
    description: "Both guards document their intent in place; rendered behavior is unchanged (arch loop 100, Instivo loop 1110)"
    requirement: APPLY-06
    verification:
      - kind: integration
        ref: "chezmoi execute-template loop over linux-arch/linux-endeavouros/linux-cachyos -> 100"
        status: pass
      - kind: integration
        ref: "chezmoi execute-template loop over Zup/Itau/empty/Instivo -> 1110"
        status: pass
      - kind: integration
        ref: "bash ci/render.sh gate --only ...554 --only ...655 linux-arch linux-user -> GATE OK"
        status: pass
    human_judgment: false
  - id: D2
    description: "coderabbit installer removed; encrypted coderabbit auth and its .coderabbit/** ignore lines untouched"
    requirement: APPLY-06
    verification:
      - kind: integration
        ref: "git ls-files <coderabbit script> is empty; git diff --quiet HEAD -- home/private_dot_coderabbit"
        status: pass
      - kind: integration
        ref: "grep -c '^\\.coderabbit/\\*\\*' home/.chezmoiignore.tmpl -> 2"
        status: pass
    human_judgment: false
  - id: D3
    description: "docs describe the CI, how to run it locally, D-09 handling and Plan B"
    requirement: REL-05
    verification:
      - kind: other
        ref: "grep gates: codeberg-small, forgejo-runner, ci/render.sh, no 'Não há suíte de testes automatizados'"
        status: pass
    human_judgment: false
  - id: D4
    description: "APPLY-06 and ROADMAP Phase 1 criterion 3 describe the guard as documented legacy"
    requirement: APPLY-06
    verification:
      - kind: other
        ref: "grep -c 'fica desativado como legado' REQUIREMENTS.md == 1; grep -c 'legado que nunca passa' ROADMAP.md == 1"
        status: pass
    human_judgment: false

duration: 27 min
completed: 2026-12-01
status: complete
---

# Phase 1 Plan 4: Guards, coderabbit removal and CI documentation Summary

**Instivo guard documented as legacy that never passes, pure-Arch exclusion explained in place, coderabbit installer removed, and the CI plus Plan B written up for the next operator**

## Performance

- **Duration:** 27 min
- **Started:** 2026-12-01T19:08:00Z
- **Completed:** 2026-12-01T19:35:00Z
- **Tasks:** 3
- **Files modified:** 14 (one deleted)

## Accomplishments
- `workplace/script_is_instivo` and `linux/script_arch_based_only` explain their intent in a header comment; rendered output is byte-identical to HEAD (`100` and `1110` loops).
- The two Instivo VPN scripts carry a legacy marker and stay in the repository, disabled by design (D-01).
- The coderabbit installer is gone (D-03); the encrypted auth file and its `.coderabbit/**` ignore lines are untouched (D-09).
- `docs/convencoes-e-testes.md` now describes what the CI checks, how to reproduce it locally, how encrypted files are handled, and Plan B with a self-hosted `forgejo-runner` (D-04).
- APPLY-06 and ROADMAP Phase 1 criterion 3 match D-01/D-02.

## Task Commits

Each task was committed atomically:

1. **Task 1: Tracer — guards document their intent, Instivo scripts marked legacy** - `0ff63a7` (docs)
2. **Task 2: Remove coderabbit, mark ignore entries, update arquitetura/stack/README** - `851a173` (docs)
3. **Task 3: CI + Plan B docs, estrutura, APPLY-06 wording** - `868ec9b` (docs)

## Files Created/Modified
- `home/.chezmoitemplates/workplace/script_is_instivo` - legacy header, logic untouched
- `home/.chezmoitemplates/linux/script_arch_based_only` - multilib/AUR rationale in the header
- `home/.chezmoiscripts/linux/run_once_after_554-install-openvpn3.sh.tmpl` - legacy marker line
- `home/.chezmoiscripts/linux/run_once_after_655-configure-vpn-instivo.sh.tmpl` - legacy marker line
- `home/.chezmoiscripts/unix/run_once_after_515-install-coderabbit-cli.sh.tmpl` - deleted
- `home/.chezmoiignore.tmpl` - Instivo entries marked legacy
- `ci/render.sh` - drift check no longer uses `--config /dev/null`
- `docs/arquitetura.md`, `docs/stack-e-integracoes.md`, `docs/convencoes-e-testes.md`, `docs/estrutura.md`, `README.md` - aligned with the code
- `.planning/REQUIREMENTS.md`, `.planning/ROADMAP.md` - APPLY-06 and criterion 3 reworded

## Decisions Made
- Pure Arch remains excluded from `script_arch_based_only`; the rule and its reasons are recorded in the guard header rather than in a new `.chezmoi.yaml.tmpl` key (which would need `chezmoi init` on every machine).
- The coderabbit installer is deleted while its encrypted auth file stays, because the ignore lines protect the secret, not the script.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 3 - Blocking] `ci/render.sh gate` reported 43 false drift errors per profile on Windows**
- **Found during:** Task 1 (guard render verification)
- **Issue:** The gate's drift block rendered fixtures with `--config /dev/null`. Native Windows chezmoi rejects that path (`invalid config: //./nul: : unknown format`), so the fixture key list came back empty and every base key was reported missing. `cmd_drift` already used a real empty config file, so `drift` passed while `gate` failed.
- **Fix:** Write `{}` to a temp file and pass that to `--config`, mirroring `cmd_drift`.
- **Files modified:** `ci/render.sh`
- **Verification:** `bash ci/render.sh gate --only ...554 --only ...655 linux-arch linux-user` now prints `GATE OK` with `drift=0`.
- **Committed in:** `0ff63a7` (Task 1 commit)

**2. [Rule 1 - Bug] Verification baseline `3bebc56` does not exist in this clone**
- **Found during:** Task 2 (coderabbit removal verification)
- **Issue:** The plan's `git diff --quiet 3bebc56 -- home/private_dot_coderabbit` cannot run; that commit is from the planning clone.
- **Fix:** Substituted equivalent checks against HEAD and history: `git diff --quiet HEAD -- home/private_dot_coderabbit` and `git log -- home/private_dot_coderabbit` (last touched by pre-phase commits `2941f72`, `749ca23`).
- **Files modified:** none
- **Verification:** both checks clean.
- **Committed in:** n/a (verification-only deviation)

**3. [Rule 1 - Bug] §6 "Lacunas conhecidas" still claimed there was no automatic syntax check**
- **Found during:** Task 3 (documenting the CI)
- **Issue:** The bullet contradicted the new CI description in the same section.
- **Fix:** Reworded the two stale bullets to describe what the CI does and does not cover.
- **Files modified:** `docs/convencoes-e-testes.md`
- **Verification:** section reads consistently; no stale claim remains.
- **Committed in:** `868ec9b` (Task 3 commit)

---

**Total deviations:** 3 auto-fixed (1 blocking, 2 bug)
**Impact on plan:** The `ci/render.sh` fix was required for the plan's own verification to run on Windows; the other two are verification and doc consistency only. No scope creep.

## Issues Encountered
- `shellcheck` and `jq` were not on PATH; `bash ci/bootstrap-tools.sh` installed the pinned versions into `/tmp/dotfiles-ci-tools`. `bootstrap-tools.sh` used the existing `chezmoi v2.73.3` instead of the pinned `2.74.2`.

## User Setup Required

None - no external service configuration required.

## Next Phase Readiness
- APPLY-06 and REL-05 documentation work is complete; plan 01-05 adds the regression checks and the self-test to the workflow.
- The `ci/render.sh` drift fix is a prerequisite for a green `gate` on Windows Git Bash, which plan 01-05's full battery depends on.

---
*Phase: 01-apply-em-todo-perfil-e-ci*
*Completed: 2026-12-01*

## Self-Check: PASSED

- Guard render loops: `100` and `1110` (identical to HEAD)
- `bash ci/render.sh gate --only ...554 --only ...655 linux-arch linux-user` → `GATE OK`
- coderabbit script untracked; `home/private_dot_coderabbit` unchanged; two `.coderabbit/**` lines present
- All Task 2 and Task 3 grep gates pass
- Commits: `0ff63a7`, `851a173`, `868ec9b`
