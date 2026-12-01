#!/usr/bin/env bash
# Regressões do comportamento corrigido na fase 1: o gate de renderização não vê
# bugs que não quebram template (M2, M4, B7), então cada um é asserido aqui sobre
# a saída renderizada.
#
# Fonte dos bugs: docs/pontos-de-atencao.md e .planning/phases/01-apply-em-todo-perfil-e-ci/.
# Este script só renderiza: não roda `chezmoi apply` nem executa a saída, e nunca
# toca em caminho com `encrypted_` (D-07, D-09).

set -euo pipefail

CI_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SOURCE_ROOT="${SOURCE_ROOT:-$(cd "$CI_DIR/.." && pwd)}"
CI_PROFILES_DIR="${CI_PROFILES_DIR:-$SOURCE_ROOT/ci/profiles}"
export SOURCE_ROOT CI_PROFILES_DIR

TOTAL=13
PASSED=0
FAILED=0

# Uma base config só, reaproveitada por todos os renders.
if [ -z "${CI_BASE_CONFIG:-}" ]; then
  CI_BASE_CONFIG="$(mktemp "${TMPDIR:-/tmp}/regressions-base-XXXXXX.yaml")"
  if ! bash "$CI_DIR/render.sh" base-config "$CI_BASE_CONFIG"; then
    echo "ERROR: falha ao gerar a base config" >&2
    rm -f "$CI_BASE_CONFIG"
    exit 1
  fi
  trap 'rm -f "${CI_BASE_CONFIG:-}"' EXIT
fi
export CI_BASE_CONFIG

RENDER_OUT=""
RENDER_ERR=""

# render PROFILE FILE [OVERRIDE_JSON] — guarda a saída em RENDER_OUT.
render() {
  local profile="$1"
  local file="$2"
  local json="${3:-}"
  local err_file
  err_file="$(mktemp "${TMPDIR:-/tmp}/regressions-err-XXXXXX")"
  RENDER_OUT=""
  RENDER_ERR=""

  if [ -n "$json" ]; then
    if RENDER_OUT="$(bash "$CI_DIR/render.sh" one "$profile" "$SOURCE_ROOT/$file" "$json" 2>"$err_file")"; then
      rm -f "$err_file"
      return 0
    fi
  else
    if RENDER_OUT="$(bash "$CI_DIR/render.sh" one "$profile" "$SOURCE_ROOT/$file" 2>"$err_file")"; then
      rm -f "$err_file"
      return 0
    fi
  fi

  RENDER_ERR="$(head -1 "$err_file" 2>/dev/null || true)"
  rm -f "$err_file"
  return 1
}

# run ID DESCRIPTION FUNCTION — imprime PASS/FAIL e acumula o contador.
run() {
  local id="$1"
  local desc="$2"
  shift 2
  local reason
  if reason="$("$@" 2>&1)"; then
    echo "PASS $id: $desc"
    PASSED=$((PASSED + 1))
  else
    [ -n "$reason" ] || reason="check falhou"
    echo "FAIL $id: $reason"
    FAILED=$((FAILED + 1))
  fi
}

render_or_fail() {
  render "$@" || {
    echo "${RENDER_ERR:-render falhou}"
    return 1
  }
}

# A4 (docs/pontos-de-atencao.md): o override do systemd em modo root usava
# features.ai.ollama.environments e o bloco inteiro sumia da renderização.
c_a4() {
  render_or_fail linux-arch "home/.chezmoiscripts/linux/run_once_after_504-install-ollama.sh.tmpl" || return 1
  grep -qxF 'Environment=OLLAMA_HOST=127.0.0.1:11434' <<<"$RENDER_OUT" \
    || { echo "sem Environment=OLLAMA_HOST=127.0.0.1:11434"; return 1; }
}

# A5: termux.zsh.tmpl lia features.ai.omniroute.domain, chave inexistente.
c_a5() {
  render_or_fail termux "home/dot_zshrc.d/termux.zsh.tmpl" || return 1
  grep -qF 'qr-ssh()' <<<"$RENDER_OUT" \
    || { echo "sem qr-ssh() na saída renderizada"; return 1; }
}

# M2 (composio): o := dentro do {{ if }} criava variável nova e o Composio
# nunca era instalado.
c_m2_composio() {
  render_or_fail linux-arch "home/.chezmoiscripts/unix/run_once_after_590-install-ai-tools.sh.tmpl" || return 1
  grep -qF 'Installing composio (Curl)' <<<"$RENDER_OUT" \
    || { echo "sem Installing composio (Curl)"; return 1; }
}

# M2 (multiplexer): mesmo := , no bloco npm do herdr.
c_m2_multiplexer() {
  render_or_fail linux-arch "home/.chezmoiscripts/unix/run_once_after_590-install-ai-tools.sh.tmpl" || return 1
  grep -qF 'Installing herdr (Curl)' <<<"$RENDER_OUT" \
    || { echo "sem Installing herdr (Curl)"; return 1; }
}

# M2 (flag desligada): com composio.enabled=false nada de Composio é instalado.
c_m2_off() {
  render_or_fail linux-arch "home/.chezmoiscripts/unix/run_once_after_590-install-ai-tools.sh.tmpl" \
    '{"features":{"hermes":{"composio":{"enabled":false}}}}' || return 1
  ! grep -qF 'Installing composio' <<<"$RENDER_OUT" \
    || { echo "instala Composio com a flag desligada"; return 1; }
}

# M4: reinstalar o Ollama em modo user apagava ~/.ollama inteiro (models e
# chave de identidade). Só o binário e a lib podem ser removidos.
c_m4() {
  render_or_fail linux-user "home/.chezmoiscripts/linux/run_once_after_504-install-ollama.sh.tmpl" || return 1
  grep -qxF 'rm -f "$INSTALL_DIR/bin/ollama"' <<<"$RENDER_OUT" \
    || { echo 'sem rm -f "$INSTALL_DIR/bin/ollama"'; return 1; }
  if grep -qE '^[[:space:]]*rm -r[f]* +("?\$HOME|~)/\.ollama/?"?[[:space:]]*$' <<<"$RENDER_OUT"; then
    echo 'remove $HOME/.ollama inteiro'
    return 1
  fi
}

# B7: a versão fixa do Ollama no macOS lia features.ai.ollama.version.
c_b7() {
  render_or_fail macos "home/.chezmoiscripts/darwin/run_once_after_504-install-ollama-darwin.sh.tmpl" \
    '{"features":{"ollama":{"install":true,"version":"v0.40.18"}}}' || return 1
  grep -qxF 'OLLAMA_VERSION="v0.40.18"' <<<"$RENDER_OUT" \
    || { echo 'sem OLLAMA_VERSION="v0.40.18"'; return 1; }
}

# HW-103: o instalador do rtl8821ce não renderizava com a flag ligada.
c_hw103() {
  render_or_fail linux-arch "home/.chezmoiscripts/linux/run_once_before_103-install-rtl8821ce-driver.sh.tmpl" \
    '{"features":{"rtl8821ce":{"install":true}}}' || return 1
  grep -qF 'rtl8821ce-dkms-git' <<<"$RENDER_OUT" \
    || { echo "sem rtl8821ce-dkms-git"; return 1; }
}

# HW-104: o driver cirrus para MacBook não renderizava com linuxonmac.
c_hw104() {
  render_or_fail linux-arch "home/.chezmoiscripts/linux/run_once_before_104-install-cirrus-driver-for-macbook.tmpl" \
    '{"settings":{"linuxonmac":true}}' || return 1
  grep -qF 'linux-headers' <<<"$RENDER_OUT" \
    || { echo "sem linux-headers"; return 1; }
}

# REL-04 (lazygit): descoberta de versão via github_latest_tag, sem curl|grep|sed.
c_rel04_lazygit() {
  render_or_fail linux-arch "home/.chezmoiscripts/unix/run_once_after_529-install-lazygit.sh.tmpl" || return 1
  grep -qF 'github_latest_tag jesseduffield/lazygit' <<<"$RENDER_OUT" \
    || { echo "sem github_latest_tag jesseduffield/lazygit"; return 1; }
  if grep -qE '\| *(grep|sed) ' <<<"$RENDER_OUT"; then
    echo "usa pipe para grep/sed"
    return 1
  fi
}

# REL-04 (atuin): idem.
c_rel04_atuin() {
  render_or_fail linux-arch "home/.chezmoiscripts/unix/run_once_after_536-install-atuin.sh.tmpl" || return 1
  grep -qF 'github_latest_tag atuinsh/atuin' <<<"$RENDER_OUT" \
    || { echo "sem github_latest_tag atuinsh/atuin"; return 1; }
  if grep -qE '\| *(grep|sed) ' <<<"$RENDER_OUT"; then
    echo "usa pipe para grep/sed"
    return 1
  fi
}

# REL-04 (glab): usa gitlab_latest_tag, resolve o asset darwin no macOS e não
# depende do grep -P (PCRE).
c_rel04_glab() {
  render_or_fail linux-user "home/.chezmoiscripts/unix/run_once_after_528-install-glab.sh.tmpl" || return 1
  grep -qF 'gitlab_latest_tag 34675721' <<<"$RENDER_OUT" \
    || { echo "sem gitlab_latest_tag 34675721"; return 1; }
  grep -qF 'GLAB_OS="darwin"' <<<"$RENDER_OUT" \
    || { echo 'sem GLAB_OS="darwin"'; return 1; }
  if grep -qE 'grep[[:space:]]+(-[A-Za-z]*P|--perl-regexp)' <<<"$RENDER_OUT"; then
    echo "usa grep -P"
    return 1
  fi
}

# REL-04 (ollama): Linux e macOS descobrem a versão pelo helper.
c_rel04_ollama() {
  render_or_fail linux-user "home/.chezmoiscripts/linux/run_once_after_504-install-ollama.sh.tmpl" || return 1
  grep -qF 'github_latest_tag ollama/ollama' <<<"$RENDER_OUT" \
    || { echo "linux/504 sem github_latest_tag ollama/ollama"; return 1; }
  render_or_fail macos "home/.chezmoiscripts/darwin/run_once_after_504-install-ollama-darwin.sh.tmpl" \
    '{"features":{"ollama":{"install":true}}}' || return 1
  grep -qF 'github_latest_tag ollama/ollama' <<<"$RENDER_OUT" \
    || { echo "darwin/504 sem github_latest_tag ollama/ollama"; return 1; }
}

run A4             "Ollama root mode exports OLLAMA_HOST (A4)"            c_a4
run A5             "termux.zsh.tmpl renders with qr-ssh (A5)"             c_a5
run M2-composio    "Composio is installed when enabled (M2)"              c_m2_composio
run M2-multiplexer "herdr multiplexer is installed (M2)"                  c_m2_multiplexer
run M2-off         "Composio is skipped when disabled (M2)"               c_m2_off
run M4             "Ollama user mode preserves ~/.ollama (M4)"            c_m4
run B7             "Pinned Ollama version renders on macOS (B7)"          c_b7
run HW-103         "rtl8821ce driver renders with the flag on"            c_hw103
run HW-104         "cirrus driver renders with linuxonmac"                c_hw104
run REL04-lazygit  "lazygit uses github_latest_tag"                       c_rel04_lazygit
run REL04-atuin    "atuin uses github_latest_tag"                         c_rel04_atuin
run REL04-glab     "glab uses gitlab_latest_tag and darwin asset"         c_rel04_glab
run REL04-ollama   "Ollama installers use github_latest_tag"              c_rel04_ollama

if [ "$FAILED" -gt 0 ]; then
  echo "REGRESSIONS FAILED (failed=$FAILED of $TOTAL)"
  exit 1
fi

echo "REGRESSIONS OK (checks=$TOTAL)"
exit 0
