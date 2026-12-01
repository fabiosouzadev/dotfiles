#!/usr/bin/env bash
# Autoteste do CI: reintroduz cada bug da fase 1 numa cópia descartável da árvore
# e prova que a checagem correspondente fica vermelha.
#
# É a prova do critério de sucesso 5 ("o CI falha se um bug como A4 ou A5 voltar"):
# um gate verde só vale se souber ficar vermelho. As mutações acontecem SOMENTE em
# cópias em `mktemp -d`; a árvore real nunca é tocada (T-01-16), nenhum arquivo
# `encrypted_*` é copiado (D-09) e nenhum script renderizado é executado (D-07).

set -euo pipefail

CI_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SOURCE_ROOT="${SOURCE_ROOT:-$(cd "$CI_DIR/.." && pwd)}"

MUTATIONS=7
CAUGHT=0
MISSED=0

COPIES=()
cleanup() {
  local d
  for d in ${COPIES[@]+"${COPIES[@]}"}; do
    [ -n "$d" ] && rm -rf "$d"
  done
}
trap cleanup EXIT

# make_copy — copia .chezmoiroot, ci/ e home/ para um diretório temporário,
# podando qualquer caminho com encrypted_.
make_copy() {
  local copy
  copy="$(mktemp -d "${TMPDIR:-/tmp}/gsd-selftest-XXXXXX")"

  if ! ( cd "$SOURCE_ROOT" \
      && find .chezmoiroot ci home -path '*/encrypted_*' -prune -o -type f -print0 \
      | xargs -0 cp --parents -t "$copy" ); then
    echo "ERROR: falha ao montar a cópia de autoteste" >&2
    rm -rf "$copy"
    return 1
  fi

  if find "$copy" -path '*encrypted_*' -print -quit | grep -q .; then
    echo "ERROR: D-09: arquivo encrypted_ foi copiado para a árvore de autoteste" >&2
    rm -rf "$copy"
    return 2
  fi

  printf '%s\n' "$copy"
}

# make_copy_for VAR — roda make_copy e registra o caminho no chamador.
# (make_copy roda em subshell via $( ), então o array COPIES só é atualizado aqui.)
make_copy_for() {
  local __var="$1" __copy
  if ! __copy="$(make_copy)"; then
    return 1
  fi
  COPIES+=("$__copy")
  printf -v "$__var" '%s' "$__copy"
}

# --- Probes -----------------------------------------------------------------

# gate_ok COPY ONLY PROFILE — baseline: o gate tem de passar.
gate_ok() {
  local copy="$1" only="$2" profile="$3" out rc
  out="$(env SOURCE_ROOT="$copy" CI_PROFILES_DIR="$copy/ci/profiles" \
    bash "$copy/ci/render.sh" gate --only "$only" "$profile" 2>&1)" && rc=0 || rc=$?
  if [ "$rc" -ne 0 ]; then
    echo "baseline gate falhou: $(tail -1 <<<"$out")"
    return 1
  fi
}

# gate_fails COPY EXPECTED_LINE ONLY PROFILE — a mutação tem de derrubar o gate.
gate_fails() {
  local copy="$1" expected="$2" only="$3" profile="$4" out rc
  out="$(env SOURCE_ROOT="$copy" CI_PROFILES_DIR="$copy/ci/profiles" \
    bash "$copy/ci/render.sh" gate --only "$only" "$profile" 2>&1)" && rc=0 || rc=$?
  if [ "$rc" -eq 0 ]; then
    echo "gate passou, esperava falha"
    return 1
  fi
  if ! grep -qF "$expected" <<<"$out"; then
    echo "linha esperada ausente: $expected"
    return 1
  fi
}

regressions_ok() {
  local copy="$1" out rc
  out="$(env SOURCE_ROOT="$copy" CI_PROFILES_DIR="$copy/ci/profiles" \
    bash "$copy/ci/check-regressions.sh" 2>&1)" && rc=0 || rc=$?
  if [ "$rc" -ne 0 ]; then
    echo "baseline check-regressions falhou: $(grep '^FAIL ' <<<"$out" | head -1)"
    return 1
  fi
}

regressions_fails() {
  local copy="$1" expected="$2" out rc
  out="$(env SOURCE_ROOT="$copy" CI_PROFILES_DIR="$copy/ci/profiles" \
    bash "$copy/ci/check-regressions.sh" 2>&1)" && rc=0 || rc=$?
  if [ "$rc" -eq 0 ]; then
    echo "check-regressions passou, esperava falha"
    return 1
  fi
  if ! grep -qF "$expected" <<<"$out"; then
    echo "linha esperada ausente: $expected"
    return 1
  fi
}

compose_ok() {
  local copy="$1" out rc
  out="$(env SOURCE_ROOT="$copy" CI_PROFILES_DIR="$copy/ci/profiles" \
    bash "$copy/ci/compose-config.sh" 2>&1)" && rc=0 || rc=$?
  if [ "$rc" -ne 0 ]; then
    echo "baseline compose-config falhou: $(grep '^COMPOSE FAIL' <<<"$out" | head -1)"
    return 1
  fi
}

compose_fails() {
  local copy="$1" expected="$2" out rc
  out="$(env SOURCE_ROOT="$copy" CI_PROFILES_DIR="$copy/ci/profiles" \
    bash "$copy/ci/compose-config.sh" 2>&1)" && rc=0 || rc=$?
  if [ "$rc" -eq 0 ]; then
    echo "compose-config passou, esperava falha"
    return 1
  fi
  if ! grep -qF "$expected" <<<"$out"; then
    echo "linha esperada ausente: $expected"
    return 1
  fi
}

# --- Mutações (aplicam só na cópia) -----------------------------------------

mut_a4() {
  local f="$1/home/.chezmoiscripts/linux/run_once_after_504-install-ollama.sh.tmpl"
  sed -i 's/range \.features\.ollama\.environments/range .features.ai.ollama.environments/' "$f"
  grep -qF 'range .features.ai.ollama.environments' "$f"
}

mut_a5() {
  local f="$1/home/dot_zshrc.d/termux.zsh.tmpl"
  sed -i 's/\.termux\.ssh\.vps_host/.features.ai.omniroute.domain/g' "$f"
  grep -qF '.features.ai.omniroute.domain' "$f"
}

# Só a primeira linha com composio.install + `featureEnabled = and` (o bloco
# curl): mutar o bloco npm seria um probe vazio, porque o multiplexer não
# depende dessa flag.
mut_m2() {
  local f="$1/home/.chezmoiscripts/unix/run_once_after_590-install-ai-tools.sh.tmpl"
  sed -i '0,/composio\.install.*featureEnabled = and/s/\(composio\.install.*featureEnabled\) = /\1 := /' "$f"
  grep -qF '$featureEnabled := and' "$f"
}

mut_m4() {
  local f="$1/home/.chezmoiscripts/linux/run_once_after_504-install-ollama.sh.tmpl"
  sed -i '/rm -f "\$INSTALL_DIR\/bin\/ollama"/i rm -rf "$HOME/.ollama"' "$f"
  grep -qF 'rm -rf "$HOME/.ollama"' "$f"
}

mut_b7() {
  local f="$1/home/.chezmoiscripts/darwin/run_once_after_504-install-ollama-darwin.sh.tmpl"
  sed -i 's/{{ \.features\.ollama\.version }}/{{ .features.ai.ollama.version }}/g' "$f"
  grep -qF '{{ .features.ai.ollama.version }}' "$f"
}

# $(whoami) sem quotes dispara SC2046 no shellcheck.
mut_sc() {
  local f="$1/home/.chezmoiscripts/linux/run_once_before_215-install-virtualisation.sh.tmpl"
  printf '\nsudo usermod -a -G kvm $(whoami)\n' >> "$f"
  grep -qF 'sudo usermod -a -G kvm $(whoami)' "$f"
}

mut_compose() {
  local f="$1/home/dot_local/opt/stacks/redis/compose.yaml.tmpl"
  printf '\nbroken: [\n' >> "$f"
  grep -qF 'broken: [' "$f"
}

# --- Baseline: os probes precisam passar na árvore sem mutação --------------

echo "== Baseline (árvore sem mutação) =="
if ! make_copy_for BASE_COPY; then
  echo "SELF-TEST FAILED (não foi possível montar a cópia baseline)"
  exit 1
fi
baseline_failed=0

for probe in \
  "gate 504:$(gate_ok "$BASE_COPY" home/.chezmoiscripts/linux/run_once_after_504 linux-arch)" \
  "gate termux:$(gate_ok "$BASE_COPY" home/dot_zshrc.d/termux.zsh.tmpl termux)" \
  "check-regressions:$(regressions_ok "$BASE_COPY")" \
  "gate 215:$(gate_ok "$BASE_COPY" home/.chezmoiscripts/linux/run_once_before_215 linux-arch)" \
  "compose-config:$(compose_ok "$BASE_COPY")"; do
  name="${probe%%:*}"
  reason="${probe#*:}"
  if [ -n "$reason" ]; then
    echo "BASELINE FAIL $name: $reason"
    baseline_failed=$((baseline_failed + 1))
  else
    echo "BASELINE OK $name"
  fi
done

if [ "$baseline_failed" -gt 0 ]; then
  echo "SELF-TEST FAILED (baseline falhou; um probe vermelho não prova nada)"
  exit 1
fi

# --- Mutações ---------------------------------------------------------------

run_mutation() {
  local id="$1" mutate="$2" probe="$3"
  local copy reason
  if ! make_copy_for copy; then
    echo "MISSED $id: falha ao montar a cópia"
    MISSED=$((MISSED + 1))
    return
  fi
  if ! "$mutate" "$copy"; then
    echo "MISSED $id: a mutação não foi aplicada"
    MISSED=$((MISSED + 1))
    return
  fi
  if reason="$("$probe" "$copy" 2>&1)"; then
    echo "CAUGHT $id"
    CAUGHT=$((CAUGHT + 1))
  else
    echo "MISSED $id: $reason"
    MISSED=$((MISSED + 1))
  fi
}

probe_a4() {
  gate_fails "$1" 'RENDER FAIL [linux-arch] home/.chezmoiscripts/linux/run_once_after_504-install-ollama.sh.tmpl' \
    home/.chezmoiscripts/linux/run_once_after_504 linux-arch
}
probe_a5() {
  gate_fails "$1" 'RENDER FAIL [termux] home/dot_zshrc.d/termux.zsh.tmpl' \
    home/dot_zshrc.d/termux.zsh.tmpl termux
}
probe_m2() { regressions_fails "$1" 'FAIL M2-composio'; }
probe_m4() { regressions_fails "$1" 'FAIL M4'; }
probe_b7() { regressions_fails "$1" 'FAIL B7'; }
probe_sc() {
  gate_fails "$1" 'SHELLCHECK [linux-arch]' \
    home/.chezmoiscripts/linux/run_once_before_215 linux-arch
}
probe_compose() { compose_fails "$1" 'COMPOSE FAIL redis'; }

run_mutation MUT-A4      mut_a4      probe_a4
run_mutation MUT-A5      mut_a5      probe_a5
run_mutation MUT-M2      mut_m2      probe_m2
run_mutation MUT-M4      mut_m4      probe_m4
run_mutation MUT-B7      mut_b7      probe_b7
run_mutation MUT-SC      mut_sc      probe_sc
run_mutation MUT-COMPOSE mut_compose probe_compose

if [ "$MISSED" -gt 0 ]; then
  echo "SELF-TEST FAILED (missed=$MISSED)"
  exit 1
fi

echo "SELF-TEST OK (mutations=$MUTATIONS)"
exit 0
