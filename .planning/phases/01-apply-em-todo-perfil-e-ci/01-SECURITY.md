---
phase: "01"
slug: "apply-em-todo-perfil-e-ci"
status: verified
threats_open: 0
asvs_level: 1
created: "2026-12-01"
---

# Phase 01 — Security

> Per-phase security contract: threat register, accepted risks, and audit trail.

---

## Trust Boundaries

| Boundary | Description | Data Crossing |
|----------|-------------|---------------|
| repo → user machines | guards decide which scripts run on which machine (the former employer's VPN config must stay inert) | none |
| repo → Codeberg runner | CI renders templates with simulated data; ciphertext must never reach the runner | no secrets |
| self-test → working tree | the self-test edits files with sed; it must only touch throwaway copies | none |
| repository settings → runner | enabling Actions lets workflow code run on Codeberg or self-hosted infra with an auto-generated token | no credentials |
| public CI logs → anyone | logs of a public repository's runs are world-readable | none (paths + placeholder only) |
| docs → future operator | Plan B instructions decide where a CI runner with repository access lives | none |

---

## Threat Register

| Threat ID | Category | Component | Severity | Disposition | Mitigation | Status |
|-----------|----------|-----------|----------|-------------|------------|--------|
| T-01-01 | Information Disclosure | ci/render.sh decrypt handling | high | mitigate | decrypt stubbed with `ci-placeholder-secret`; gate exits 2 if `decrypt` survives; candidates prune `/encrypted_`; no gpg/key/`secrets.*` in the workflow (D-09) | closed |
| T-01-02 | Tampering | ci/bootstrap-tools.sh downloads | high | mitigate | versions + SHA-256 literals pinned; `sha256sum` before extract; mismatch deletes and exits 1 | closed |
| T-01-03 | Tampering | workflow `uses:` checkout | medium | mitigate | fully qualified `https://data.forgejo.org/actions/checkout@<commit sha>` | closed |
| T-01-04 | Elevation of Privilege | CI executing rendered scripts | high | mitigate | render.sh runs only execute-template/target-path; no apply/managed/archive; rendered files never executed (D-07) | closed |
| T-01-05 | Denial of Service | Codeberg shared runners | low | accept | two jobs, `timeout-minutes`, `concurrency.cancel-in-progress`; follows Codeberg usage rules | closed |
| T-01-06 | Tampering | require_jq fallback download | high | mitigate | jq 1.8.2 pinned per os/arch with SHA-256; verified before chmod; mismatch deletes and returns 1 | closed |
| T-01-07 | Information Disclosure | GITHUB_TOKEN in github_latest_tag | medium | mitigate | token only in an `Authorization` header; hermetic case 2 asserts absence from stdout/stderr | closed |
| T-01-08 | Tampering | release tag interpolated into URLs | medium | mitigate | tag must match the version regex before use | closed |
| T-01-09 | Denial of Service (data loss) | Ollama user-mode reinstall | high | mitigate | only bin/lib removed; models and identity key preserved; regression M4 asserts it | closed |
| T-01-10 | Tampering | lazygit/atuin/glab/ollama tarballs | medium | accept | official HTTPS release URLs; upstream publishes no uniform checksum scheme; pinning is REL-02 (Phase 4) | closed |
| T-01-11 | Elevation of Privilege | 590 renders Composio `curl \| bash` | medium | accept | requested by APPLY-03/SC2; gated by `features.hermes.composio.enabled`, HTTPS from composio.dev | closed |
| T-01-12 | Tampering | 202 deb URLs tested at template time | low | accept | URLs come from tracked data; only the emptiness-test timing moved | closed |
| T-01-13 | Elevation of Privilege | Instivo VPN scripts (linux/554, linux/655) | low | mitigate | guard logic unchanged (render loops `100`/`1110`); no `Instivo` workplace value anywhere; scripts marked legacy (D-01) | closed |
| T-01-14 | Information Disclosure | coderabbit encrypted auth file | low | mitigate | file untouched (`git diff --quiet HEAD -- home/private_dot_coderabbit`); both `.coderabbit/**` ignore lines present (D-09) | closed |
| T-01-15 | Elevation of Privilege | Plan B self-hosted runner (documented) | medium | mitigate | docs recommend not running the runner on the production VPS; workflow uses no secrets | closed |
| T-01-16 | Tampering | ci/self-test.sh mutations | medium | mitigate | mutations only in `mktemp -d` copies; before/after `git status --porcelain` verified identical; copies removed by trap | closed |
| T-01-17 | Information Disclosure | self-test copies | medium | mitigate | `find … -path '*/encrypted_*' -prune` when copying + exit-2 check on copied paths (D-09) | closed |
| T-01-18 | Repudiation (gate integrity) | vacuous probes | medium | mitigate | each mutation confirmed applied; every probe passes on an unmutated copy first | closed |
| T-01-19 | Elevation of Privilege | Actions enabled with auto token | medium | mitigate | workflow uses no `secrets.*` and never the auto token; checkpoint instructs no secret or key | closed |
| T-01-20 | Information Disclosure | public run logs | low | mitigate | logs show source paths, PASS/FAIL lines and the literal placeholder; decrypt stubbed (D-09) | closed |
| T-01-21 | Elevation of Privilege | Plan B self-hosted runner | medium | mitigate | docs recommend a machine other than the production VPS; label switch is the only change | closed |
| T-01-SC | Tampering | package installs | high | mitigate | no npm/pip/cargo installs in the phase; every binary comes from the pinned, SHA-256-verified bootstrap | closed |

*Status: open · closed*
*Severity: critical > high > medium > low — only open threats at or above workflow.security_block_on count toward threats_open*
*Disposition: mitigate (implementation required) · accept (documented risk) · transfer (third-party)*

---

## Accepted Risks Log

| Risk ID | Threat Ref | Rationale | Accepted By | Date |
|---------|------------|-----------|-------------|------|
| R-01-05 | T-01-05 | Shared Codeberg runners may be slow/unavailable; two small jobs, timeout and cancel-in-progress bound the exposure | plan 01-01 | 2026-12-01 |
| R-01-10 | T-01-10 | Upstream tarballs have no uniform checksum scheme; HTTPS release URLs accepted as-is; pinning deferred to Phase 4 (REL-02) | plan 01-02 | 2026-12-01 |
| R-01-11 | T-01-11 | Composio `curl \| bash` line re-enabled on request (APPLY-03), gated by feature flag and HTTPS | plan 01-03 | 2026-12-01 |
| R-01-12 | T-01-12 | Deb URL emptiness test moved to template time; URLs still come from tracked data | plan 01-03 | 2026-12-01 |

---

## Security Audit Trail

| Audit Date | Threats Total | Closed | Open | Run By |
|------------|---------------|--------|------|--------|
| 2026-12-01 | 22 | 22 | 0 | gsd-secure-phase (L1 grep-level, ASVS 1) |

---

## Sign-Off

- [x] All threats have a disposition (mitigate / accept / transfer)
- [x] Accepted risks documented in Accepted Risks Log
- [x] `threats_open: 0` confirmed
- [x] `status: verified` set in frontmatter

**Approval:** verified 2026-12-01