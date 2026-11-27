#!/bin/bash
# =============================================================================
# PortLans RPGMAKER MV/MZ - instalador/atualizador para Termux (Android)
# Atualiza os scripts do projeto sem apagar jogos, logs, plugins ou memoria.
# PORTLANS_AUTO_UPDATE=1 identifica esta versao com atualizacao automatica.
# Uso: bash instalar.sh
# =============================================================================
PORTLANS_AUTO_UPDATE=1
AQUI="$(cd "$(dirname "$0")" && pwd)"
PL="$AQUI/portlans.sh"
REPO_RAW="https://raw.githubusercontent.com/yuki-bits/PortLans-RPGMAKER-MV-MZ/main"

say()  { printf '\n==> %s\n' "$*"; }
fail() { printf '\n[ERRO] %s\n' "$*"; exit 1; }

if [ -z "${PREFIX:-}" ] || [[ "$PREFIX" != *com.termux* ]]; then
  echo "Este instalador e para o Termux (Android)."
  echo "Em Linux/PC instale python3 e Pillow com suporte a WebP."
  echo "Depois rode: PORTLANS_DIR=\"\$HOME/PortLans\" bash portlans.sh --instalar-comandos"
  exit 1
fi

# Autoatualizacao dos dois scripts do repositorio. So substitui arquivos depois
# de baixar e validar ambos. Mantem a pasta de dados /storage/emulated/0/PortLans.
if [ "${PORTLANS_PULOU_AUTOUPDATE:-0}" != "1" ]; then
  say "1/6 Verificando atualizacoes do PortLans no GitHub"
  if ! command -v curl >/dev/null 2>&1; then
    pkg install -y curl || fail "Nao consegui instalar curl para verificar atualizacoes."
  fi
  TMP="$(mktemp -d "$AQUI/.portlans-update.XXXXXX")" || fail "Nao consegui criar pasta temporaria."
  trap 'rm -rf "$TMP"' EXIT
  if curl -fsSL --retry 2 --connect-timeout 20 "$REPO_RAW/portlans.sh" -o "$TMP/portlans.sh" \
     && curl -fsSL --retry 2 --connect-timeout 20 "$REPO_RAW/instalar.sh" -o "$TMP/instalar.sh"; then
    grep -q '^PORTLANS_VERSAO=' "$TMP/portlans.sh" || fail "O motor remoto nao passou na validacao. Arquivos locais preservados."
    grep -q '^PORTLANS_AUTO_UPDATE=1$' "$TMP/instalar.sh" || fail "O instalador remoto ainda nao tem o atualizador. Arquivos locais preservados."
    [ -s "$TMP/portlans.sh" ] && [ -s "$TMP/instalar.sh" ] || fail "Download incompleto. Arquivos locais preservados."

    REMOTE_ENGINE="$(grep -m1 '^PORTLANS_VERSAO=' "$TMP/portlans.sh" | cut -d'"' -f2)"
    LOCAL_ENGINE="$(grep -m1 '^PORTLANS_VERSAO=' "$PL" 2>/dev/null | cut -d'"' -f2 || true)"
    REMOTE_INSTALLER_HASH="$(sha256sum "$TMP/instalar.sh" | cut -d' ' -f1)"
    LOCAL_INSTALLER_HASH="$(sha256sum "$AQUI/instalar.sh" | cut -d' ' -f1)"
    REMOTE_ENGINE_HASH="$(sha256sum "$TMP/portlans.sh" | cut -d' ' -f1)"
    LOCAL_ENGINE_HASH="$(sha256sum "$PL" 2>/dev/null | cut -d' ' -f1 || true)"

    if [ "$REMOTE_INSTALLER_HASH" != "$LOCAL_INSTALLER_HASH" ] || [ "$REMOTE_ENGINE_HASH" != "$LOCAL_ENGINE_HASH" ]; then
      STAMP="$(date +%Y%m%d_%H%M%S)"
      [ ! -f "$AQUI/instalar.sh" ] || cp -p "$AQUI/instalar.sh" "$AQUI/instalar.sh.bak.$STAMP" || fail "Falha no backup do instalador."
      [ ! -f "$PL" ] || cp -p "$PL" "$PL.bak.$STAMP" || fail "Falha no backup do motor."
      chmod +x "$TMP/instalar.sh" "$TMP/portlans.sh"
      mv -f "$TMP/portlans.sh" "$PL" || fail "Falha ao atualizar o motor."
      mv -f "$TMP/instalar.sh" "$AQUI/instalar.sh" || fail "Falha ao atualizar o instalador."
      trap - EXIT
      rm -rf "$TMP"
      say "Atualizacao aplicada (motor remoto: $REMOTE_ENGINE; motor local anterior: ${LOCAL_ENGINE:-desconhecido})."
      exec env PORTLANS_PULOU_AUTOUPDATE=1 bash "$AQUI/instalar.sh" "$@"
    else
      say "PortLans ja esta atualizado (motor $REMOTE_ENGINE)."
    fi
  else
    echo "Aviso: nao foi possivel consultar o GitHub. Vou continuar com os arquivos locais, sem altera-los."
  fi
  trap - EXIT
  rm -rf "$TMP"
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
FIM
