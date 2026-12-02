# AGENTS.md

Notas para agentes que trabalham neste repositório (chezmoi; o source dir é `home/`).

## Memória do projeto: Hindsight

- O usuário quer o Hindsight usado neste projeto. Banco: `coding-agent::chezmoi` (ferramentas `hindsight_*` do MCP `hindsight`).
- Enquanto a correção D-09 da Phase 2 (`.planning/phases/02-rede-da-vps-com-caddy-e-tailscale/02-CONTEXT.md`) não estiver aplicada na VPS, com o Caddy mandando `/v1/*` para `hindsight:8888`, tudo o que se grava no Hindsight se perde sem erro: o `apiUrl` cai no control plane, que responde 404, e o plugin trata 404 como "vazio". Confira `hindsight_sync_status` (`gitlogPresent: true`) antes de confiar em `hindsight_ingest_document` ou `hindsight_capture_initiative`.
- Depois da correção, registrar no Hindsight as decisões de cada fase (os `*-CONTEXT.md` de `.planning/phases/`).

## Convenções

- Planejamento com GSD em `.planning/`; o estado fica em `.planning/STATE.md`.
- Documentação voltada ao usuário em pt-BR, em `docs/`.
- Commits em Conventional Commits, em inglês, direto em `main` (remoto no Codeberg). O CI (`.forgejo/workflows/validate.yml`) roda a cada push.
- Agentes não leem, não decifram, não editam e não recriam arquivos `encrypted_*.asc`.
