# Phase 2: Rede da VPS com Caddy e Tailscale - Discussion Log

> **Audit trail only.** Do not use as input to planning, research, or execution agents.
> Decisions are captured in CONTEXT.md — this log preserves the alternatives considered.

**Date:** 2026-12-02
**Phase:** 02-rede-da-vps-com-caddy-e-tailscale
**Areas discussed:** What stays public, Tailnet panel URLs, Hindsight (follow-up)

Gray areas offered but not selected: Client routes and domain; SSH and security list (left to Claude's discretion in CONTEXT.md).

---

## What stays public

### Which APIs that your tools call should stay public on 443 (HTTPS plus their own token)? (multi-select)

| Option | Description | Selected |
|--------|-------------|----------|
| OmniRoute API (Recommended) | Claude Code, Codex, opencode and openclaude call it; the Zup profile uses its own key. Keep public if the Zup/Itaú machines can't run Tailscale. REQUIRE_API_KEY=true is already on, and HTTPS stops the key from crossing the internet in clear text. | ✓ |
| Hindsight API (Recommended) | The coding-agent hooks and MCP call it with the tenant API key, on work machines too. Its dashboard (9999) stays tailnet-only either way. | ✓ |
| Hermes API (8642) | hermes-api.<domain>. Keep public only if something outside the tailnet calls it, such as a webhook or a remote client. | ✓ |

**User's choice:** All three stay public on 443 over HTTPS.

### Which of these apps should keep a public HTTPS subdomain on 443? (multi-select)

| Option | Description | Selected |
|--------|-------------|----------|
| Matrix (Recommended) | Synapse at matrix.fabiosouzadev.mywire.org (the server_name) with federation on. Tailnet-only would end federation and require Tailscale on every Matrix client. | ✓ |
| Open WebUI | chat.<domain>, which has its own login. Public means it works from any browser. | ✓ |
| OpenKnowledge | ok.<domain> for notes. The compose sets no auth, so research should check whether it has its own login before it goes public. | ✓ |

**User's choice:** All three stay public on 443 over HTTPS.

### If a service kept public has no login or token of its own (OpenKnowledge, Hermes API), what should happen?

| Option | Description | Selected |
|--------|-------------|----------|
| Move it to the tailnet (Recommended) | Rule: anything public must require its own login or token. No new secrets or moving parts. | ✓ |
| Basic auth in Caddy | Stays public behind a Caddy basic_auth password stored as encrypted_*.asc created by the user. | |
| Keep it public anyway | Accept the risk and record it in the docs. | |

**User's choice:** Move it to the tailnet.

### Where should the Camofox API (9377) be reachable after this phase?

| Option | Description | Selected |
|--------|-------------|----------|
| Docker network only (Recommended) | No host port; only sibling containers on camofox-network (Hermes) can call it. | ✓ |
| Also on the tailnet | Agents on the user's machines could drive the browser remotely, served by Caddy on the tailnet. | |
| You decide | Research picks the narrowest option that keeps it working. | |

**User's choice:** Docker network only.

---

## Tailnet panel URLs

### How do you want to open the admin panels from the tailnet?

| Option | Description | Selected |
|--------|-------------|----------|
| One ts.net name, port each (Recommended) | e.g. https://<vps>.<tailnet>.ts.net:5001. Caddy gets the certificate from tailscaled and listens only on the Tailscale IP. No custom Caddy build, no new secret, same port numbers. | ✓ |
| A ts.net name per panel | e.g. https://dockge.<tailnet>.ts.net. Needs the caddy-tailscale plugin (custom build plus a Tailscale auth key) or Tailscale Services. | |
| Own-domain names on tailnet | e.g. dockge.fabiosouzadev.mywire.org pointing at the Tailscale IP, certificate via DNS-01. Custom Caddy build plus a DDNS API token. | |

**User's choice:** One ts.net name, a port per panel.

### Uptime Kuma mounts docker.sock with write access. Which way should it go?

| Option | Description | Selected |
|--------|-------------|----------|
| Read-only socket proxy (Recommended) | docker-socket-proxy with only read-only container endpoints; keeps Docker Container monitors (Phase 3, REL-06). | ✓ |
| No socket at all | Remove the mount; HTTP/TCP/push monitors only. | |

**User's choice:** Read-only socket proxy.

### Should the Dockge console (DOCKGE_ENABLE_CONSOLE=true) stay once Dockge is tailnet-only?

| Option | Description | Selected |
|--------|-------------|----------|
| Keep the console (Recommended) | Only tailnet devices reach it, and docker.sock is already root-equivalent. | ✓ |
| Turn the console off | Smaller blast radius; use SSH for shell work. | |

**User's choice:** Keep the console.

### noVNC moves behind Caddy on the tailnet. What happens to raw VNC (5901)?

| Option | Description | Selected |
|--------|-------------|----------|
| noVNC only (Recommended) | One way in, in the browser over HTTPS through Caddy. | ✓ |
| Keep raw VNC on tailnet | For a native VNC client, bound to the Tailscale IP only. | |

**User's choice:** noVNC only.

---

## Hindsight (follow-up after the context was written)

The user asked to use Hindsight for this project. Diagnosis: the bank `coding-agent::chezmoi` was empty because `apiUrl` (`https://hindsight.fabiosouzadev.mywire.org`) reaches the control plane (9999). Every `/v1/...` call returned an HTML 404, which the plugin treats as "empty", so writes were silently dropped.

### Como seguimos com a correção do Hindsight?

| Option | Description | Selected |
|--------|-------------|----------|
| Hotfix agora (Recomendado) | Change Caddyfile.tmpl so /v1/* goes to hindsight:8888, commit to main; the user runs chezmoi apply on the VPS and reloads Caddy; then validate and write the phase decisions to Hindsight. | |
| Deixar para a fase 2 | Becomes the first item of the plan (NET-06) in /gsd-plan-phase 2; Hindsight keeps not recording until the phase is executed. | ✓ |
| Endereço próprio para a API | New hindsight-api.<domain> pointing to 8888 and a new apiUrl in coding-agent.json.tmpl; needs chezmoi apply on every machine. | |

**User's choice:** Deixar para a fase 2 — first item of the Phase 2 plan (CONTEXT.md D-09, D-10).

---

## Claude's Discretion

- Client routes (NET-05, NET-06): public HTTPS URLs for every profile, from variables in `home/.chezmoidata/vps/` (follows from the public APIs decision).
- Canonical domain (HYG-01): research proposes; `fabiosouzadev.mywire.org` stays because it is the Matrix server_name.
- OmniRoute Live WS (20132), Matrix federation over 443, Caddy ↔ tailscaled integration, host firewall, Docker networks for Dockge/Camofox.
- SSH and security list final rules (NET-01, NET-04), with a documented way back; the user decides when applying NET-04.
- Name and structure of the new doc in `docs/`.

## Deferred Ideas

None.
