---
phase: 01-apply-em-todo-perfil-e-ci
plan: 05
subsystem: testing
tags: [ci, regression, mutation-test, shellcheck, forgejo]

# Dependency graph
requires:
  - phase: 01-apply-em-todo-perfil-e-ci
    provides: ci/render.sh, ci/compose-config.sh and the 01-02/01-03 fixes asserted here
provides:
  - ci/check-regressions.sh with 13 targeted render assertions
  - ci/self-test.sh with 7 mutation tests proving the gate has teeth
  - templates job running gate + regressions + helper tests + self-test
affects: [phase-02, phase-04, ci]

actuals:
  tokens: 5736
  tasks: 2
  commits: 2

tech-stack:
  added: []
  patterns:
    - "Mutation testing on throwaway copies: mutate, confirm applied, probe must go red"
    - "Baseline-first probes: a red probe only counts after the same probe passes unmutated"

key-files:
  created:
    - ci/check-regressions.sh
    - ci/self-test.sh
  modified:
    - ci/render.sh
    - ci/test-release-helpers.sh
    - .forgejo/workflows/validate.yml

key-decisions:
  - "Each mutation runs in its own copy of .chezmoiroot, ci/ and home/, with encrypted_* pruned (D-09)"
  - "B7 and REL04-ollama probes set features.ollama.install=true, because the darwin installer body is wrapped in that flag"
  - "The templates job timeout went from 5 to 15 minutes to fit the added battery"

patterns-established:
  - "check-regressions.sh: one render per check, collect failures, print PASS/FAIL <id> and a summary line"

requirements-completed: [REL-05, APPLY-01, APPLY-02, APPLY-03, APPLY-04, APPLY-05]

coverage:
  - id: D1
    description: "13 regression checks assert A4, A5, M2 (composio, multiplexer, flag off), M4, B7, the driver branches and REL-04 discovery on rendered output"
    requirement: REL-05
    verification:
      - kind: integration
        ref: "bash ci/check-regressions.sh -> REGRESSIONS OK (checks=13)"
        status: pass
    human_judgment: false
  - id: D2
    description: "7 mutations each turn the matching check red, and the real tree is unchanged"
    requirement: REL-05
    verification:
      - kind: integration
        ref: "bash ci/self-test.sh -> SELF-TEST OK (mutations=7); git status --porcelain identical before/after"
        status: pass
    human_judgment: false
  - id: D3
    description: "The templates job runs gate, regressions, helper tests and self-test in order; compose job unchanged"
    requirement: REL-05
    verification:
      - kind: other
        ref: "chezmoi execute-template over validate.yml -> 5 run steps"
        status: pass
    human_judgment: false
  - id: D4
    description: "Full battery green locally: gate (5 profiles), regressions 13, helpers 9, compose 14, self-test 7"
    requirement: REL-05
    verification:
      - kind: integration
        ref: "bash ci/render.sh gate; ci/check-regressions.sh; ci/test-release-helpers.sh; ci/compose-config.sh; ci/self-test.sh"
        status: pass
    human_judgment: false

duration: 56 min
completed: 2026-12-01
status: complete
---

# Phase 1 Plan 5: Regression checks and mutation self-test Summary

**13 render assertions for the phase-1 bugs plus 7 mutation tests that prove each one turns the CI red, wired into the templates job**

## Performance

- **Duration:** 56 min
- **Started:** 2026-12-01T19:35:00Z
- **Completed:** 2026-12-01T20:31:00Z
- **Tasks:** 2
- **Files modified:** 5 (2 created)

## Accomplishments
- `ci/check-regressions.sh` asserts the fixed behavior of A4, A5, M2 (composio, multiplexer, flag off), M4, B7, HW-103, HW-104 and the four REL-04 call sites on rendered output: `REGRESSIONS OK (checks=13)`.
- `ci/self-test.sh` puts each bug back into a throwaway copy and proves the matching check goes red: `SELF-TEST OK (mutations=7)`; the real tree is byte-identical before and after.
- The `templates` job now runs `bootstrap-tools`, `gate`, `check-regressions`, `test-release-helpers` and `self-test`; the `compose` job is unchanged.
- Full battery green locally: gate on 5 profiles (`GATE OK`), regressions 13, helpers 9, compose 14, self-test 7.

## Task Commits

Each task was committed atomically:

1. **Task 1: Tracer — 13 regression checks and the workflow step** - `c5d514f` (test)
2. **Task 2: Mutation self-test, final workflow, full green battery** - `452e8c2` (test)

## Files Created/Modified
- `ci/check-regressions.sh` - 13 checks, one base config, PASS/FAIL per id
- `ci/self-test.sh` - 7 mutations in `mktemp -d` copies, baseline-first probes
- `ci/render.sh` - `one`/`base-config` temp-file and trap fixes; shellcheck detection fix
- `ci/test-release-helpers.sh` - strips the Go comment block before sourcing the partial
- `.forgejo/workflows/validate.yml` - two new steps, templates timeout 15 min

## Decisions Made
- Probes for B7 and REL04-ollama set `features.ollama.install=true`; without it the darwin installer body never renders, so the check would assert nothing.
- The self-test baseline runs every probe once on an unmutated copy, so a red result is attributable to the mutation and not to the copy.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 3 - Blocking] `ci/render.sh one` and `base-config` always failed**
- **Found during:** Task 1 (writing the regression checks)
- **Issue:** `render_one` never redirected the rendered output to `$work/dest`, so `tr -d '\r' < "$work/dest"` failed; and the EXIT trap read `$work` after the `local` left scope, aborting with `work: unbound variable`. `base-config` had the same trap bug.
- **Fix:** redirect the chezmoi output to `$work/dest`, and use `${work:-}` in every trap.
- **Files modified:** `ci/render.sh`
- **Verification:** `render.sh one` returns 0 and prints the rendered file; `check-regressions.sh` runs end to end.
- **Committed in:** `c5d514f` (Task 1 commit)

**2. [Rule 3 - Blocking] The gate never counted a single shellcheck finding**
- **Found during:** Task 2 (MUT-SC was not caught)
- **Issue:** `if ! shellcheck ... | while ... done | grep -q .` runs under `set -o pipefail`; shellcheck's non-zero exit made the negated pipeline always true, so every finding took the "no findings" branch. `shellcheck_failures=0` was meaningless.
- **Fix:** capture shellcheck output into a variable first, then test whether it is non-empty.
- **Files modified:** `ci/render.sh`
- **Verification:** MUT-SC is now caught (`SHELLCHECK [linux-arch]`); the real tree still reports 0 findings across 139 shellchecked scripts on 5 profiles.
- **Committed in:** `452e8c2` (Task 2 commit)

**3. [Rule 1 - Bug] `ci/test-release-helpers.sh` failed all 9 cases**
- **Found during:** Task 2 (full battery)
- **Issue:** the script concatenated `script_release_helpers` raw into a sourceable file; the leading `{{/* ... */}}` Go comment broke bash at line 8, so every case returned 127.
- **Fix:** delete the `{{/* ... */}}` block with sed while building the helper file.
- **Files modified:** `ci/test-release-helpers.sh`
- **Verification:** `RELEASE HELPERS OK (cases=9)`.
- **Committed in:** `452e8c2` (Task 2 commit)

**4. [Rule 2 - Missing Critical] templates job timeout too short for the added battery**
- **Found during:** Task 2 (workflow wiring)
- **Issue:** the job ran 5 minutes with only the gate; the self-test alone copies the tree 8 times and re-runs the 13 checks five times.
- **Fix:** `timeout-minutes: 15` on the templates job only; the compose job stays at 5.
- **Files modified:** `.forgejo/workflows/validate.yml`
- **Verification:** workflow still parses; 5 run steps in the templates job.
- **Committed in:** `452e8c2` (Task 2 commit)

**5. [Rule 1 - Bug] Two probe expectations in the plan could not hold as written**
- **Found during:** Task 1
- **Issue:** B7 and REL04-ollama assert on the darwin installer with only a version override, but the macOS fixture has `features.ollama.install: false`, so the whole body is skipped. `GLAB_OS="darwin"` is not a whole line either (`    Darwin) GLAB_OS="darwin" ;;`).
- **Fix:** add `install: true` to those two overrides and match `GLAB_OS="darwin"` as a substring.
- **Files modified:** `ci/check-regressions.sh`
- **Verification:** all 13 checks pass and each mutation turns its own check red.
- **Committed in:** `c5d514f` (Task 1 commit)

---

**Total deviations:** 5 auto-fixed (2 blocking, 2 bug, 1 missing critical)
**Impact on plan:** Three of the five are defects in code the phase already shipped (render.sh, test-release-helpers.sh) that made the planned verification impossible; fixing them was required for the plan's own success criteria. No scope creep.

## Issues Encountered
- The self-test takes several minutes on Windows Git Bash because every probe re-renders through chezmoi (~0.6 s per call) and each mutation copies the tree.
- `bash ci/bootstrap-tools.sh` used the preinstalled `chezmoi v2.73.3` instead of the pinned `2.74.2`; `shellcheck 0.11.0` and `jq 1.8.2` came from the pinned download.

## User Setup Required

None - no external service configuration required.

## Next Phase Readiness
- Success criterion 5 is now machine-checked locally and in CI.
- Plan 01-06 remains: push to Codeberg and confirm the workflow is green on the hosted runner (human-verify checkpoint).

---
*Phase: 01-apply-em-todo-perfil-e-ci*
*Completed: 2026-12-01*

## Self-Check: PASSED

- `bash ci/check-regressions.sh` → 13 PASS lines, `REGRESSIONS OK (checks=13)`
- `bash ci/self-test.sh` → 7 CAUGHT, `SELF-TEST OK (mutations=7)`, `git status --porcelain` unchanged
- `bash ci/render.sh gate` → `GATE OK`, 5 clean PROFILE lines, 0 shellcheck findings
- `bash ci/test-release-helpers.sh` → `RELEASE HELPERS OK (cases=9)`; `bash ci/compose-config.sh` → `COMPOSE OK (stacks=14)`
- Commits: `c5d514f`, `452e8c2`
