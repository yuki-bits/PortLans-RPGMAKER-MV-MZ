#!/bin/bash
# =============================================================================
#  PortLans RPGMAKER MV/MZ - instalador para o Termux (Android)
#  Instala o que o PortLans precisa, cria a pasta PortLans e os comandos
#  "portar", "correcao" e "portlans". Pode rodar de novo quando quiser.
#
#  Uso:   bash instalar.sh
# =============================================================================
AQUI="$(cd "$(dirname "$0")" && pwd)"
PL="$AQUI/portlans.sh"

say()  { printf '\n==> %s\n' "$*"; }
fail() { printf '\n[ERRO] %s\n' "$*"; exit 1; }

[ -f "$PL" ] || fail "portlans.sh nao esta na mesma pasta do instalador ($AQUI)."

if [ -z "${PREFIX:-}" ] || [[ "$PREFIX" != *com.termux* ]]; then
  echo "Este instalador e para o Termux (Android)."
  echo "Em Linux/PC instale por conta propria: python3 e a biblioteca Pillow (com suporte a WebP),"
  echo "e rode:  PORTLANS_DIR=\"\$HOME/PortLans\" bash portlans.sh --instalar-comandos"
  exit 1
fi

say "1/5 Acesso ao armazenamento do celular"
if [ -w /storage/emulated/0 ] 2>/dev/null; then
  echo "ok, ja liberado."
else
  echo "O Android vai pedir permissao: toque em PERMITIR."
  termux-setup-storage
  for _ in 1 2 3 4 5 6 7 8 9 10; do
    [ -w /storage/emulated/0 ] 2>/dev/null && break
    sleep 2
  done
  [ -w /storage/emulated/0 ] 2>/dev/null || fail "Sem acesso ao armazenamento. Rode 'termux-setup-storage', toque em Permitir e execute este instalador de novo."
  echo "ok, liberado."
fi

say "2/5 Atualizando a lista de pacotes do Termux"
pkg update -y || echo "(aviso: nao consegui atualizar a lista; tentando instalar mesmo assim)"

say "3/5 Instalando python, Pillow (imagens) e WebP"
if ! pkg install -y python python-pillow libwebp; then
  echo "Instalacao direta falhou; tentando atualizar os pacotes e repetir..."
  pkg upgrade -y || true
  pkg install -y python python-pillow libwebp || fail "Nao consegui instalar python/Pillow. Veja docs/INSTALACAO-NO-TERMUX.md (secao 'Se der erro')."
fi
pkg install -y pngquant >/dev/null 2>&1 && echo "pngquant instalado (opcional)." || echo "pngquant nao instalado (so serve para a opcao --pngquant; tudo bem)."

say "4/5 Conferindo as bibliotecas"
python3 -c "import PIL" 2>/dev/null || fail "Pillow nao carregou. Rode: pkg install python-pillow"
if python3 -c "import sys; from PIL import features; sys.exit(0 if features.check('webp') else 1)" 2>/dev/null; then
  echo "Pillow com WebP: ok."
elif command -v dwebp >/dev/null 2>&1; then
  echo "Pillow sem WebP, mas o dwebp esta instalado: ok."
else
  fail "Nem Pillow com WebP nem dwebp disponiveis. Rode: pkg install libwebp python-pillow"
fi

say "5/5 Criando a pasta PortLans e os comandos"
bash "$PL" --instalar-comandos || fail "Nao consegui criar a pasta/comandos."

say "Conferencia final"
bash "$PL" --verificar || true

cat << 'FIM'

Pronto! Como usar:
  1) Coloque o APK (ou a pasta do jogo) em:  PortLans > "1 - Coloque seu APK aqui"
  2) No Termux digite:  portar
  3) Copie o resultado de "2 - Jogos portados" para a pasta ports do aparelho.
Dica: em ports demorados, rode antes  termux-wake-lock  para o Android nao pausar o Termux.
FIM
