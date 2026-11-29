#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
INSTALLER="$ROOT/instalar.sh"
ENGINE="$ROOT/portlans.sh"

fail() {
  printf '[FALHOU] %s\n' "$*" >&2
  exit 1
}

[ -s "$INSTALLER" ] || fail "instalar.sh ausente ou vazio"
[ -s "$ENGINE" ] || fail "portlans.sh ausente ou vazio"

bash -n "$INSTALLER" || fail "erro de sintaxe em instalar.sh"
bash -n "$ENGINE" || fail "erro de sintaxe em portlans.sh"

grep -q '^PORTLANS_AUTO_UPDATE=1$' "$INSTALLER" || fail "marcador de autoatualização ausente"
grep -q '^PORTLANS_VERSAO=' "$ENGINE" || fail "marcador de versão do motor ausente"
grep -q 'sha256sum' "$INSTALLER" && printf '[INFO] Verificação SHA256 encontrada.\n' || printf '[INFO] Esta versão ainda não implementa verificação SHA256 no instalador.\n'

printf '[OK] Smoke tests do instalador concluídos.\n'
