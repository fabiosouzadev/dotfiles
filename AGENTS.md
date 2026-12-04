# AGENTS.md

Notas para agentes que trabalham neste repositório (chezmoi; o source dir é `home/`).

## Memória do projeto: Hindsight

- O usuário quer o Hindsight usado neste projeto. Banco: `coding-agent::chezmoi` (ferramentas `hindsight_*` do MCP `hindsight`).
- A correção D-09 da Phase 2 (`.planning/phases/02-rede-da-vps-com-caddy-e-tailscale/02-CONTEXT.md`) está aplicada na VPS (commit `12bdda1`: nos sites do Hindsight, `/v1/*` e `/mcp/*` vão para `hindsight:8888`). A gravação funciona: `hindsight_ingest_document` responde `{"ok": true, "doc_id": ...}`, e uma falha volta como erro.
- Ainda pendente do D-10: o seed do git não aparece (`hindsight_sync_status` com `gitlogPresent: false`) e não há knowledge pages. `gitlogPresent` não indica se a gravação funciona.
- Gravados em 2026-12-04: `PROJECT.md`, `01-CONTEXT.md`, `02-CONTEXT.md` e o mapa de `.planning/codebase/` (títulos `Codebase map: <DOC>.md (chezmoi)`), menos o `TESTING.md`, que voltou 403 na rede corporativa.
- Ao fechar o discuss de cada fase, gravar o `*-CONTEXT.md` dela. Ao refazer o mapa, gravar os docs de novo com os mesmos títulos (o `doc_id` sai do título).
- Documento grande vai pelo servidor MCP via stdio (`node ~/.hindsight/coding-agents/dist/mcp-server.js`, com o repositório como cwd), com o conteúdo lido do arquivo, em vez de colado na chamada.
- Em máquina do trabalho (proxy corporativo), gravação pode voltar 403 e `hindsight_reflect` 502, com página HTML em pt-BR que não vem do Hindsight. Nesse caso, repetir de outra rede.

## Convenções

- Planejamento com GSD em `.planning/`; o estado fica em `.planning/STATE.md`.
- Documentação voltada ao usuário em pt-BR, em `docs/`.
- Commits em Conventional Commits, em inglês, direto em `main` (remoto no Codeberg). O CI (`.forgejo/workflows/validate.yml`) roda a cada push.
- Agentes não leem, não decifram, não editam e não recriam arquivos `encrypted_*.asc`.
- Todo arquivo criado ou editado usa fim de linha LF, nunca CRLF, como o repositório no Codeberg. O `.gitattributes` (`* text=auto eol=lf`) normaliza o que entra no índice, mas não a cópia de trabalho, e é dela que o chezmoi aplica. No Windows, confira depois de gravar: `git ls-files --eol <arquivo>` deve mostrar `w/lf`; se mostrar `w/crlf`, corrija com `sed -i 's/\r$//' <arquivo>`.
