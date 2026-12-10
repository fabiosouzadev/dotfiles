# Feature Landscape

**Domain:** hardening de dotfiles chezmoi públicos multi-plataforma + VPS pessoal self-hosted
**Researched:** 2026-12-10

## Table Stakes

Sem isso a configuração fica insegura ou não confiável.

| Feature | Why Expected | Complexity | Notes |
|---------|--------------|------------|-------|
| Nenhum segredo em texto claro no repo público | Repo público com mirror; qualquer clone guarda tudo | Med | Cookie `li_at`, token do CodeArtifact, 3 chaves no histórico |
| Varredura de segredos antes do push (gitleaks em pre-commit + CI) | Hoje nada barra o próximo vazamento | Low | Allowlist por caminho para `.asc`/`.age` |
| Revogação/rotação antes de reescrever o histórico | Reescrever não desfaz o vazamento | Low (manual) | Passo do usuário |
| Só 80/443 públicos; painéis e `docker.sock` fora da internet | Core value; portas do Docker furam o `ufw` | High | Partindo de D-01..D-10 |
| Clientes falando com a VPS só por HTTPS | A chave do OmniRoute trafega em HTTP hoje | Med | Depende das variáveis de domínio |
| Caminho de volta documentado antes de mexer na rede | Evita trancar SSH/Tailscale | Low | Inclui o console da Oracle como acesso de emergência |
| CI que renderiza cada perfil e barra regressões | Um repo para 7+ perfis; o erro só aparece no apply | Med | Restaurar de `ab483ce^` |
| Backup fora do provedor + restore testado | Perder disco/instância = perder dados | Med | restic + B2 (API S3) |
| Recuperação da chave de criptografia documentada | Sem a chave, os 44 `.asc` são irrecuperáveis | Low | Com zonas, vira "recuperação das chaves" |
| Segredos decifrados com permissão restrita | 27 arquivos saem 0644 | Low | Prefixo `private_` |
| Allow-list de segredos por perfil | Cada máquina recebe só o que usa | Med | Pré-requisito da separação de chaves |
| Docs batendo com a config | Agentes e o usuário agem sobre fatos errados | Med (contínuo) | Doc no mesmo commit da config |

## Differentiators

| Feature | Value Proposition | Complexity | Notes |
|---------|-------------------|------------|-------|
| Uma chave por zona (pessoal, VPS, Itaú) | Comprometer um dispositivo não abre tudo | High | Recriptografia com helper + confirmação do usuário |
| Chaves de API por dispositivo, revogáveis (Itaú) | Revogar sem rotacionar tudo | Low-Med | Mesmo padrão de `omniroute-key-zup` |
| Autoteste por mutação no CI | Garante que as regressões nomeadas pegam de fato | Med | Existia no ciclo 1 (`ci/self-test.sh`) |
| Guarda contra remoção silenciosa no CI | Falha se `ci/`, `.forgejo/`, `AGENTS.md` ou `.planning/` sumirem | Low | Responde diretamente ao `ab483ce` |
| Checagem de recipients no CI | Cada `.asc` cifrado para a zona certa (`gpg --list-packets`, sem decifrar) | Med | Protege a separação por zona |
| Alertas de disco/memória e do backup | Antecipa queda; avisa backup falho | Low | Push monitors do Uptime Kuma |
| Bootstrap reproduzível documentado | Recriar a VPS com o repo + checklist | Med | |
| Sync helpers que só adicionam seus caminhos | Evita commits com deleções acidentais | Low | |
| Teste de bootstrap em container limpo | Pega ordem quebrada no primeiro apply | High | Candidato a v2 |

## Anti-Features

| Anti-Feature | Why Avoid | What to Do Instead |
|--------------|-----------|-------------------|
| Kubernetes, Prometheus, réplicas | VPS pessoal de um nó | Backup + restore testado |
| Terraform/OCI CLI para a security list | Mudança rara e manual | Registro em `docs/` |
| `basic_auth` no Caddy para painéis | Rejeitado no D-02; senha vira a única barreira | Tailnet |
| Cofre central (Vaultwarden/rbw) | Stack nova, fora do escopo | GPG por zona |
| Migrar GPG→age só por migrar | Não reduz o risco por si | Separar chaves |
| Reescrever histórico sem revogar | Clones e caches guardam o antigo | Revogar antes |
| Painel "temporariamente" em HTTP público | Vira permanente | Tailnet desde o início |

## Feature Dependencies

```
Registro da security list + caminho de volta → qualquer mudança de rede
Variáveis de domínio/IP → URLs HTTPS dos clientes → remover listeners http://:<porta> → reduzir a security list
CI restaurado → refactors de rede e de segredos (rede de segurança)
gitleaks → limpeza dos segredos → reescrita do histórico (não reintroduzir)
Revogação das chaves vazadas → reescrita do histórico
Allow-list por perfil → chaves por zona (cada máquina só recebe o que sua chave abre)
Chaves por zona → procedimento de recuperação das chaves → senha do restic cifrada para a zona VPS
Socket proxy → Uptime Kuma sem docker.sock → monitores Docker (healthcheck do Hindsight)
Decisões finais de rede e de backup → bootstrap documentado
```

## Mapeamento do PROJECT.md

| Frente (Active) | Classificação | Observação |
|-----------------|---------------|------------|
| Rede da VPS | Table stakes | Prioridade; a redução da security list é manual |
| CI | Table stakes | Rede de segurança de todo o resto |
| 15 bugs | Misto | 1 (release helper), 2-4 (sync/doctor), 5-6 (Termux/SSH) afetam fluxos críticos; 10-15 são menores |
| Segredos: limpeza, gitleaks, allow-list, `private_`, helpers | Table stakes | |
| Segredos: chave por zona, chaves do Itaú | Differentiator | Alto valor, alto custo manual |
| Backup | Table stakes | |
| Bootstrap | Differentiator | |
| Versões fixas e higiene | Table stakes parcial (M5) + higiene | |
| Docs | Table stakes contínuo | |

**Table stakes que faltam no PROJECT.md (sugestão):**
- Runbook de rotação de segredos: o que rotacionar, onde e em que ordem.
- Restore periódico (drill), não só uma vez.
- Acesso de emergência à VPS (console serial / Cloud Shell da Oracle) dentro do caminho de volta.
- Para onde vão os alertas do Uptime Kuma (Matrix, e-mail).
- Proteção da `main` contra force-push fora da janela da reescrita.
- Guarda no CI contra remoção silenciosa de arquivos críticos.

## Itens sem decisão

| Item | Classificação | Recomendação |
|------|---------------|--------------|
| Redis sem auth | Higiene de segurança (Low) | Barato: `requirepass` vindo do `.env` cifrado, ou documentar a fronteira de rede. Sugestão: incluir no ciclo junto da rede |
| Confirmações de agentes desligadas + telemetria | Low | Religar as confirmações no perfil de trabalho (Itaú) junto da frente de segredos; o resto fica fora |
| Blocklist de preview do Synapse curta | Segurança (Low), barato | Incluir na frente de rede: copiar a lista recomendada pelo Synapse (inclui `169.254.0.0/16`, `100.64.0.0/10`, faixas IPv6 privadas) |
| Gargalos de performance e limites de escala | Fora | Reavaliar no próximo ciclo; heap do OmniRoute (B5) já está no escopo |

## MVP Recommendation

Prioridade sugerida, respeitando o core value (rede) e o risco ativo:
1. Contenção imediata de segredos (cookie e token fora do código, gitleaks, revogação) — risco ativo e barato
2. CI restaurado com guarda contra remoção — rede de segurança
3. Rede da VPS — core value
4. Allow-list + `private_`, depois chaves por zona
5. Backup + recuperação das chaves + alertas

Adiar: teste de bootstrap em container limpo (alto custo), supply chain ampla (fora do escopo).

## Sources

- `.planning/PROJECT.md` e `.planning/codebase/CONCERNS.md` (Missing Critical Features, Test Coverage Gaps, Security Considerations) — HIGH (fonte local)
- Docs oficiais listadas em STACK.md — HIGH/MEDIUM
