---
phase: 01-apply-em-todo-perfil-e-ci
reviewed: 2026-12-01T23:16:00Z
depth: standard
files_reviewed: 10
files_reviewed_list:
  - ci/render.sh
  - ci/check-regressions.sh
  - ci/self-test.sh
  - ci/test-release-helpers.sh
  - .forgejo/workflows/validate.yml
  - home/.chezmoitemplates/workplace/script_is_instivo
  - home/.chezmoitemplates/linux/script_arch_based_only
  - home/.chezmoiscripts/linux/run_once_after_554-install-openvpn3.sh.tmpl
  - home/.chezmoiscripts/linux/run_once_after_655-configure-vpn-instivo.sh.tmpl
  - home/.chezmoiignore.tmpl
findings:
  critical: 0
  warning: 1
  info: 2
  total: 3
status: issues_found
---

# Phase 1: Code Review Report

**Reviewed:** 2026-12-01T23:16:00Z
**Depth:** standard
**Files Reviewed:** 10
**Status:** issues_found

## Summary

Reviewed the CI battery (`ci/render.sh`, `ci/check-regressions.sh`, `ci/self-test.sh`,
`ci/test-release-helpers.sh`), the Forgejo workflow, and the guard/script edits from plans 01-04 and
01-05. The phase's critical invariants hold: mutations happen only in throwaway copies, `encrypted_*`
paths are pruned, no rendered script is executed, no secret appears in any script or workflow, and
the fixed render pipeline passes the whole battery locally plus a real green Codeberg run (run 22).
No critical findings. One cosmetic robustness warning and two portability/documentation infos.

## Warnings

### WR-01: self-test baseline loop flattens multi-line probe failures

**File:** `ci/self-test.sh:195`
**Issue:** The baseline probes run inside `$(...)` in the `for`-list, so a probe's failure reason is
command-substituted — newlines collapse and long output truncates the diagnostic.
**Fix:** Leave as is unless baseline failures become hard to diagnose; then hoist the probes into an
explicit loop body:
```bash
baseline_run() { local name="$1"; shift; if reason="$("$@" 2>&1)"; then echo "BASELINE OK $name"; else echo "BASELINE FAIL $name: $(printf '%s' "$reason" | head -1)"; fi; }
```

## Info

### IN-01: Battery depends on GNU coreutils/sed — not portable to macOS userland

**File:** `ci/self-test.sh:36,118` · `ci/check-regressions.sh`
**Issue:** `cp --parents -t`, GNU sed `0,/re/` ranges and `sed -i` without a suffix fail on BSD
(macOS) tools. The docs state the gate runs on Windows Git Bash and Linux; macOS users running the
battery locally would hit these.
**Fix:** Document the GNU requirement (the CI runner is Linux), or switch to a small portable copy
loop if macOS local runs become a goal.

### IN-02: Windows bootstrap uses preinstalled chezmoi instead of the pinned version

**File:** `ci/bootstrap-tools.sh:98`
**Issue:** On Windows the pin only installs chezmoi when it is missing; the dev machine ran the
battery with 2.73.3 while CI pins 2.74.2. A version-sensitive render difference would only surface
in CI.
**Fix:** When the preinstalled version differs from the pin, print a warning (or install the pinned
one) — worth doing only if a version-related CI divergence ever appears.

---

_Reviewed: 2026-12-01T23:16:00Z_
_Reviewer: gsd-code-reviewer (inline — no subagent profile on this runtime)_
_Depth: standard_