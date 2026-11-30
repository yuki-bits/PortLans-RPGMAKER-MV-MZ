#!/bin/bash
# =============================================================================
# PortLans RPGMAKER MV/MZ - instalador/atualizador para Termux (Android)
# Atualiza os scripts do projeto sem apagar jogos, logs, plugins ou memoria.
# PORTLANS_AUTO_UPDATE=1 identifica esta versao com atualizacao automatica.
# Uso: bash instalar.sh
#
# PORTLANS_TRUST_V1 - verificacao local de confianca do auto-update.
# A primeira execucao ancora os hashes dos arquivos locais existentes.
# Mudancas remotas exigem confirmacao; FORCE_UPDATE pula apenas essa confirmacao.
# PORTLANS_REF pode fixar uma tag ou commit em vez da branch movel main.
# =============================================================================
PORTLANS_AUTO_UPDATE=1
AQUI="$(cd "$(dirname "$0")" && pwd)"
PL="$AQUI/portlans.sh"
INSTALADOR="$AQUI/instalar.sh"
REF="${PORTLANS_REF:-main}"
REPO_RAW="https://raw.githubusercontent.com/yuki-bits/PortLans-RPGMAKER-MV-MZ/$REF"
TRUST="$AQUI/.portlans-trust.sha256"

say()  { printf '\n==> %s\n' "$*"; }
fail() { printf '\n[ERRO] %s\n' "$*"; exit 1; }
sha()  { sha256sum "$1" | cut -d' ' -f1; }
curto() { printf '%s' "${1:-ausente}" | cut -c1-12; }

validar_script() {
  local f="$1" papel="$2"
  [ -s "$f" ] || { echo "arquivo vazio: $papel"; return 1; }
  head -n 1 "$f" | grep -Eq '^(#! */bin/(ba)?sh|#! */usr/bin/env (ba)?sh)' || {
    echo "shebang invalido: $papel"; return 1;
  }
  bash -n "$f" 2>/dev/null || { echo "sintaxe bash invalida: $papel"; return 1; }
  case "$papel" in
    portlans.sh)
      grep -q '^PORTLANS_VERSAO=' "$f" || { echo "sem PORTLANS_VERSAO: $papel"; return 1; } ;;
    instalar.sh)
      grep -q '^PORTLANS_AUTO_UPDATE=1$' "$f" || { echo "sem marcador do atualizador: $papel"; return 1; } ;;
  esac
  return 0
}

linha_trust() {
  awk -v nome="$2" '$2 == nome { print $1; exit }' "$1" 2>/dev/null
}

gravar_trust() {
  local tmp="$TRUST.tmp.$$"
  {
    printf '%s  portlans.sh\n' "$(sha "$1")"
    printf '%s  instalar.sh\n' "$(sha "$2")"
  } > "$tmp" || { rm -f "$tmp"; return 1; }
  mv -f "$tmp" "$TRUST"
}

confirmar_atualizacao() {
  [ "${PORTLANS_FORCE_UPDATE:-0}" = "1" ] && return 0
  printf '\nOs hashes locais/remotos diferem do registro de confianca.\n'
  printf 'Confira as mudancas antes de aceitar:\n'
  printf '  releases: https://github.com/yuki-bits/PortLans-RPGMAKER-MV-MZ/releases\n'
  printf '  commits:  https://github.com/yuki-bits/PortLans-RPGMAKER-MV-MZ/commits/%s\n' "$REF"
  printf '\nAplicar atualizacao? [s/N] '
  local resp=""
  read -r resp || resp=""
  case "$resp" in
    s|S|sim|SIM|Sim) return 0 ;;
    *) echo "Atualizacao cancelada. Arquivos locais preservados."; return 1 ;;
  esac
}

if [ "${PORTLANS_MODO_TESTE:-0}" != "1" ] && { [ -z "${PREFIX:-}" ] || [[ "$PREFIX" != *com.termux* ]]; }; then
  echo "Este instalador e para o Termux (Android)."
  echo "Em Linux/PC instale python3 e Pillow com suporte a WebP."
  echo "Depois rode: PORTLANS_DIR=\"\$HOME/PortLans\" bash portlans.sh --instalar-comandos"
  echo "Para testar o auto-update sem Termux: PORTLANS_MODO_TESTE=1 bash instalar.sh"
  exit 1
fi

# Autoatualizacao dos dois scripts. So substitui depois de baixar e validar ambos.
if [ "${PORTLANS_PULOU_AUTOUPDATE:-0}" != "1" ]; then
  say "1/6 Verificando atualizacoes do PortLans no GitHub (ref: $REF)"
  [ "$REF" = "main" ] && echo "Aviso: 'main' e uma branch movel. Para fixar: PORTLANS_REF=<tag-ou-commit> bash instalar.sh"

  command -v sha256sum >/dev/null 2>&1 || fail "sha256sum nao encontrado. Instale coreutils antes de atualizar."

  if [ ! -f "$TRUST" ]; then
    [ -f "$PL" ] && [ -f "$INSTALADOR" ] || fail "Sem arquivos locais para ancorar a confianca. Baixe o repositorio novamente."
    validar_script "$PL" "portlans.sh" || fail "O motor local nao passou na validacao."
    validar_script "$INSTALADOR" "instalar.sh" || fail "O instalador local nao passou na validacao."
    gravar_trust "$PL" "$INSTALADOR" || fail "Nao consegui criar o registro de confianca."
    echo "Registro de confianca criado a partir dos arquivos locais atuais."
  fi

  TRUST_ENGINE="$(linha_trust "$TRUST" portlans.sh)"
  TRUST_INST="$(linha_trust "$TRUST" instalar.sh)"
  printf '%s' "$TRUST_ENGINE" | grep -Eq '^[a-fA-F0-9]{64}$' || fail "Registro de confianca invalido (portlans.sh). Nao vou atualizar."
  printf '%s' "$TRUST_INST" | grep -Eq '^[a-fA-F0-9]{64}$' || fail "Registro de confianca invalido (instalar.sh). Nao vou atualizar."

  if ! command -v curl >/dev/null 2>&1; then
    pkg install -y curl || fail "Nao consegui instalar curl para verificar atualizacoes."
  fi
  TMP="$(mktemp -d "$AQUI/.portlans-update.XXXXXX")" || fail "Nao consegui criar pasta temporaria."
  trap 'rm -rf "$TMP"' EXIT

  if curl -fsSL --retry 2 --connect-timeout 20 "$REPO_RAW/portlans.sh" -o "$TMP/portlans.sh" \
     && curl -fsSL --retry 2 --connect-timeout 20 "$REPO_RAW/instalar.sh" -o "$TMP/instalar.sh"; then
    if validar_script "$TMP/portlans.sh" "portlans.sh" && validar_script "$TMP/instalar.sh" "instalar.sh"; then
      REMOTE_ENGINE="$(grep -m1 '^PORTLANS_VERSAO=' "$TMP/portlans.sh" | cut -d'"' -f2)"
      LOCAL_ENGINE="$(grep -m1 '^PORTLANS_VERSAO=' "$PL" 2>/dev/null | cut -d'"' -f2 || true)"
      UP_ENGINE="$(sha "$TMP/portlans.sh")"
      UP_INST="$(sha "$TMP/instalar.sh")"
      LP_ENGINE="$(sha "$PL" 2>/dev/null || true)"
      LP_INST="$(sha "$INSTALADOR" 2>/dev/null || true)"
      LOCAL_HARDENED=0
      REMOTE_HARDENED=0
      grep -q 'PORTLANS_TRUST_V1' "$INSTALADOR" 2>/dev/null && LOCAL_HARDENED=1
      grep -q 'PORTLANS_TRUST_V1' "$TMP/instalar.sh" 2>/dev/null && REMOTE_HARDENED=1

      # FORCE_UPDATE nunca permite trocar um instalador protegido por um antigo.
      if [ "$LOCAL_HARDENED" = "1" ] && [ "$REMOTE_HARDENED" = "0" ]; then
        echo "Bloqueado: a versao remota do instalador e mais antiga/menos protegida."
        echo "Mantendo os arquivos locais, mesmo com PORTLANS_FORCE_UPDATE=1."
      elif [ "$UP_ENGINE" = "$LP_ENGINE" ] && [ "$UP_INST" = "$LP_INST" ]; then
        say "PortLans ja esta atualizado (motor ${REMOTE_ENGINE:-desconhecido})."
      elif [ "$UP_ENGINE" = "$TRUST_ENGINE" ] && [ "$UP_INST" = "$TRUST_INST" ] \
           && [ "$LP_ENGINE" = "$TRUST_ENGINE" ] && [ "$LP_INST" = "$TRUST_INST" ]; then
        say "Remoto corresponde ao registro de confianca; nenhum arquivo foi alterado."
      else
        printf '\nMudanca detectada (hashes abreviados):\n'
        printf '  portlans.sh: local %s -> remoto %s\n' "$(curto "$LP_ENGINE")" "$(curto "$UP_ENGINE")"
        printf '  Instalador:  local %s -> remoto %s\n' "$(curto "$LP_INST")" "$(curto "$UP_INST")"
        printf '  Motor local: %s | motor remoto: %s\n' "${LOCAL_ENGINE:-desconhecido}" "${REMOTE_ENGINE:-desconhecido}"
        if confirmar_atualizacao; then
          STAMP="$(date +%Y%m%d_%H%M%S)"
          [ ! -f "$INSTALADOR" ] || cp -p "$INSTALADOR" "$INSTALADOR.bak_$STAMP" || fail "Falha no backup do instalador."
          [ ! -f "$PL" ] || cp -p "$PL" "$PL.bak_$STAMP" || fail "Falha no backup do motor."
          chmod +x "$TMP/instalar.sh" "$TMP/portlans.sh"
          mv -f "$TMP/portlans.sh" "$PL" || fail "Falha ao atualizar o motor."
          if ! mv -f "$TMP/instalar.sh" "$INSTALADOR"; then
            [ ! -f "$PL.bak_$STAMP" ] || mv -f "$PL.bak_$STAMP" "$PL"
            fail "Falha ao atualizar o instalador. Motor restaurado."
          fi
          gravar_trust "$PL" "$INSTALADOR" || echo "Aviso: nao foi possivel atualizar o registro de confianca."
          trap - EXIT
          rm -rf "$TMP"
          say "Atualizacao aplicada (motor remoto: ${REMOTE_ENGINE:-desconhecido}; anterior: ${LOCAL_ENGINE:-desconhecido})."
          exec env PORTLANS_PULOU_AUTOUPDATE=1 bash "$INSTALADOR" "$@"
        fi
      fi
    else
      echo "Aviso: validacao basica falhou. Arquivos locais preservados."
    fi
  else
    echo "Aviso: nao foi possivel consultar o GitHub. Vou continuar com os arquivos locais, sem altera-los."
  fi
  trap - EXIT
  rm -rf "$TMP"
fi

if [ "${PORTLANS_MODO_TESTE:-0}" = "1" ]; then
  say "Modo teste concluido: auto-update verificado. Pacotes e pastas nao foram tocados."
  exit 0
fi

[ -f "$PL" ] || fail "portlans.sh nao esta na mesma pasta do instalador ($AQUI)."

say "2/6 Acesso ao armazenamento do celular"
if [ -w /storage/emulated/0 ] 2>/dev/null; then
  echo "ok, ja liberado."
else
  echo "O Android vai pedir permissao: toque em PERMITIR."
  termux-setup-storage
  for _ in 1 2 3 4 5 6 7 8 9 10; do
    [ -w /storage/emulated/0 ] 2>/dev/null && break
    sleep 2
  done
  [ -w /storage/emulated/0 ] 2>/dev/null || fail "Sem acesso ao armazenamento. Rode termux-setup-storage, toque em Permitir e execute novamente."
  echo "ok, liberado."
fi

say "3/6 Atualizando a lista de pacotes do Termux"
pkg update -y || echo "(aviso: nao consegui atualizar a lista; tentando instalar mesmo assim)"
say "4/6 Instalando python, Pillow (imagens) e WebP"
if ! pkg install -y python python-pillow libwebp; then
  echo "Instalacao direta falhou; tentando atualizar os pacotes e repetir..."
  pkg upgrade -y || true
  pkg install -y python python-pillow libwebp || fail "Nao consegui instalar python/Pillow. Veja docs/INSTALACAO-NO-TERMUX.md."
fi
pkg install -y pngquant >/dev/null 2>&1 && echo "pngquant instalado (opcional)." || echo "pngquant nao instalado (opcional; tudo bem)."

say "5/6 Conferindo as bibliotecas"
python3 -c "import PIL" 2>/dev/null || fail "Pillow nao carregou. Rode: pkg install python-pillow"
if python3 -c "import sys; from PIL import features; sys.exit(0 if features.check('webp') else 1)" 2>/dev/null; then
  echo "Pillow com WebP: ok."
elif command -v dwebp >/dev/null 2>&1; then
  echo "Pillow sem WebP, mas o dwebp esta instalado: ok."
else
  fail "Nem Pillow com WebP nem dwebp disponiveis. Rode: pkg install libwebp python-pillow"
fi

say "6/6 Criando/atualizando a pasta PortLans e os comandos"
bash "$PL" --instalar-comandos || fail "Nao consegui criar a pasta/comandos."
say "Conferencia final"
bash "$PL" --verificar || true

cat <<'FIM'

Pronto! PortLans instalado/atualizado.
Seus jogos, logs, correcoes, plugins extras e memoria ficam na pasta de dados
/storage/emulated/0/PortLans e nao sao apagados por este atualizador.
Como usar:
  1) Coloque o APK (ou a pasta do jogo) em: PortLans > "1 - Coloque seu APK aqui"
  2) No Termux digite: portar
  3) Copie o resultado de "2 - Jogos portados" para a pasta ports do aparelho.
Para verificar atualizacoes novamente, execute: bash instalar.sh
Para fixar uma versao: PORTLANS_REF=<tag-ou-commit> bash instalar.sh
FIM
