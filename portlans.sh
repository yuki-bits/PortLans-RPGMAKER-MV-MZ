#!/bin/bash
# =============================================================================
#  PortLans RPGMAKER MV/MZ - versao 0.3 beta
#
#  Gera, a partir de uma copia SUA (legitima) de um jogo RPG Maker MV ou MZ
#  (APK ou pasta), um port de USO PESSOAL para o seu Anbernic/R36S (Knulli + pmjs),
#  rodando no Android pelo Termux. Injeta plugins que ajudam a achar erros e a
#  ganhar desempenho, e ensina o caminho: cada etapa fica registrada no log.
#
#  IMPORTANTE: o port gerado e para o SEU dispositivo, a partir da SUA copia.
#  Nao e um pacote para distribuir e NAO deve ser enviado ao PortMaster.
#  O PortLans nao inclui jogos, nao remove protecoes e nao descriptografa assets.
#
#  Uso:
#    portlans.sh                          porta tudo da pasta "1 - Coloque seu APK aqui"
#    portlans.sh <apk_ou_pasta> [opcoes]  porta um jogo especifico
#    portlans.sh --corrigir               le os logs da pasta 5 e prepara as correcoes (pasta 6)
#    portlans.sh --aplicar-log <log.txt> [pasta_do_port]
#    portlans.sh --instalar-comandos      cria os comandos portar / correcao / portlans no Termux
#    portlans.sh --verificar              confere se o celular tem tudo que o PortLans precisa
#    portlans.sh --atualizar              baixa a versao mais recente do GitHub (com backup da atual)
#
#  Opcoes de port:
#    --diag             instala o logger NM_PortFix.js (FPS / frame skip)
#    --intro            abertura animada + creditos (midia propria em _sistema/midia)
#    --no-webp          nao converte .webp -> .png (so audita)
#    --no-res           nao forca 800x600 (System.json e package.json)
#    --sem-esticar      volta ao modo antigo: forca 800x600 em vez de esticar a resolucao original
#                       (por padrao o PortLans mantem a resolucao do jogo e instala o NM_PortStretch)
#    --mz-font          (so MZ com advanced.fontSize) aumenta a fonte em 20%
#    --pngquant         otimiza PNGs pesados se pngquant existir
#    --diag-plugins     so lista os plugins incompativeis detectados
#    --keep-apk-plugins nao desativa plugins de wrapper de APK
#    --no-guard         nao instala o NM_PortGuardian (corretor em tempo real)
#    --sem-mz-native    desliga o modo MZ nativo (padrao: LIGADO para jogos MZ)
#    --tile=30          no modo MZ nativo: tamanho do tile na arte (padrao 30; original 48)
#    --cg-shift=-40     no modo MZ nativo: deslocamento horizontal da CG em pixels (padrao -40)
#    -h, --help         mostra esta ajuda
#
#  Modo MZ nativo (padrao): em RPG Maker MZ o PortLans usa 640x480 de verdade,
#  sem esticar a imagem do jogo. Isso evita o piso piscante, deixa o tile menor
#  e enquadra as CG. Em MV ele nao se aplica e o modo de tela normal continua.
#
#  Variaveis opcionais: PORTLANS_DIR (pasta base), PORTLANS_PERFIL=LEVE|MEDIO|PESADO,
#  PORTLANS_JOBS (threads), PORTLANS_FORCAR=1 (ignora a checagem de MV/MZ em APK).
# =============================================================================
set -Ee

PORTLANS_VERSAO="0.4-beta"
PORTLANS_DIR="${PORTLANS_DIR:-/storage/emulated/0/PortLans}"
PASTA_APK="$PORTLANS_DIR/1 - Coloque seu APK aqui"
BASE_PORTS="${BASE_PORTS:-$PORTLANS_DIR/2 - Jogos portados}"
PASTA_PLUGINS="$PORTLANS_DIR/3 - Plugins injetados"
PASTA_PLUGINS_EXTRAS="$PASTA_PLUGINS/Seus plugins extras (opcional)"
PASTA_LOG_FERRAMENTA="$PORTLANS_DIR/4 - Log do codigo (Termux)"
PASTA_CORRECAO="$PORTLANS_DIR/5 - Correcao de jogo (coloque os logs aqui)"
PASTA_PRONTAS="$PORTLANS_DIR/6 - Correcoes prontas (pegue aqui, por jogo)"
PASTA_SISTEMA="$PORTLANS_DIR/_sistema"
PASTA_MIDIA="$PASTA_SISTEMA/midia"
export BASE_PORTS PASTA_PLUGINS_EXTRAS
export PORTLANS_PASTA_PRONTAS="$PASTA_PRONTAS"
export PORTLANS_BLOCKLIST="${PORTLANS_BLOCKLIST:-$PASTA_SISTEMA/plugins_bloqueados.json}"

ENTRADA=""
OPT_INTRO=0
OPT_DIAG=0
OPT_NO_WEBP=0
OPT_NO_RES=0
OPT_SEM_ESTICAR=0
OPT_MZ_FONT=0
OPT_PNGQUANT=0
OPT_DIAG_PLUGINS=0
OPT_KEEP_APK_PLUGINS=0
OPT_NO_GUARD=0
OPT_MZ_NATIVE=1
OPT_TILE="30"
OPT_CG_SHIFT="-40"
OPT_APLICAR_LOG=0
OPT_CORRIGIR=0
OPT_INSTALAR=0
OPT_VERIFICAR=0
OPT_ATUALIZAR=0
MODO_AUTO=0
ENTRADA2=""

uso() {
  echo "PortLans RPGMAKER MV/MZ v$PORTLANS_VERSAO"
  echo "Facil : portlans.sh                (porta tudo da pasta 1)   |   portlans.sh --corrigir   (le os logs da pasta 5)"
  echo "Uso   : portlans.sh <apk_ou_pasta_do_jogo> [--diag] [--intro] [--no-webp] [--no-res] [--sem-esticar] [--mz-font] [--pngquant] [--diag-plugins] [--keep-apk-plugins] [--no-guard] [--sem-mz-native] [--tile=30] [--cg-shift=-40]"
  echo "Dica  : jogos MZ ja saem no modo nativo 640x480 (piso sem piscar). Use --sem-mz-native para voltar ao esticamento."
  echo "Corrigir um port a partir do log: portlans.sh --aplicar-log <log.txt> [pasta_do_port]"
  echo "Comandos no Termux: portlans.sh --instalar-comandos  (cria: portar, correcao, portlans)"
  echo "Conferir o celular  : portlans.sh --verificar        (diz o que falta instalar)"
  echo "Atualizar o PortLans: portlans --atualizar           (baixa a versao mais recente do GitHub)"
  echo "Primeira vez? Rode: bash instalar.sh   (instala o que falta)  e depois: portlans --verificar"
}

for arg in "$@"; do
  case "$arg" in
    --intro) OPT_INTRO=1 ;;
    --diag) OPT_DIAG=1 ;;
    --no-webp) OPT_NO_WEBP=1 ;;
    --no-res) OPT_NO_RES=1 ;;
    --sem-esticar) OPT_SEM_ESTICAR=1 ;;
    --mz-font) OPT_MZ_FONT=1 ;;
    --pngquant) OPT_PNGQUANT=1 ;;
    --diag-plugins) OPT_DIAG_PLUGINS=1 ;;
    --keep-apk-plugins) OPT_KEEP_APK_PLUGINS=1 ;;
    --no-guard) OPT_NO_GUARD=1 ;;
    --mz-native) OPT_MZ_NATIVE=1 ;;
    --sem-mz-native) OPT_MZ_NATIVE=0 ;;
    --tile=*) OPT_TILE="${arg#*=}" ;;
    --cg-shift=*) OPT_CG_SHIFT="${arg#*=}" ;;
    --aplicar-log) OPT_APLICAR_LOG=1 ;;
    --corrigir) OPT_CORRIGIR=1 ;;
    --instalar-comandos) OPT_INSTALAR=1 ;;
    --verificar) OPT_VERIFICAR=1 ;;
    --atualizar) OPT_ATUALIZAR=1 ;;
    -h|--help) uso; exit 0 ;;
    -*) echo "ERRO: opcao desconhecida: $arg"; uso; exit 2 ;;
    *)
      if [ -z "$ENTRADA" ]; then
        ENTRADA="$arg"
      elif [ "$OPT_APLICAR_LOG" -eq 1 ] && [ -z "$ENTRADA2" ]; then
        ENTRADA2="$arg"
      else
        echo "AVISO: argumento extra ignorado: $arg"
      fi
      ;;
  esac
done


# ----------------------------------------------------------------------------
# Pasta unica (PortLans) + modo automatico
# ----------------------------------------------------------------------------
instalar_comandos() {
  local modo="${1:-}" bindir self copia_ferr vcopia novo
  if [ -z "${PREFIX:-}" ] || [ ! -d "${PREFIX}/bin" ] || [ ! -w "${PREFIX}/bin" ]; then
    if [ "$modo" != "silencioso" ]; then
      echo "AVISO: nao estou no Termux (ou sem permissao); comandos portar/correcao nao instalados."
    fi
    return 0
  fi
  bindir="$PREFIX/bin"
  self="$(readlink -f -- "$0" 2>/dev/null || echo "$0")"
  copia_ferr="$PASTA_SISTEMA/portlans_atual.sh"
  mkdir -p "$PASTA_SISTEMA" 2>/dev/null || return 0
  if [ "$self" != "$(readlink -f -- "$copia_ferr" 2>/dev/null || echo "$copia_ferr")" ]; then
    vcopia=$(grep -m1 '^PORTLANS_VERSAO=' "$copia_ferr" 2>/dev/null | cut -d'"' -f2 || true)
    if [ -z "$vcopia" ]; then
      novo=1
    else
      novo=0
      if [ "$(printf '%s\n%s\n' "$vcopia" "$PORTLANS_VERSAO" | sort -V | tail -n 1)" = "$PORTLANS_VERSAO" ]; then novo=1; fi
    fi
    if [ "$novo" -eq 1 ]; then cp -f -- "$self" "$copia_ferr" 2>/dev/null || true; fi
  fi
  [ -f "$copia_ferr" ] || return 0
  if [ "$modo" != "silencioso" ] || [ ! -x "$bindir/portar" ] || [ ! -x "$bindir/correcao" ] || [ ! -x "$bindir/portlans" ]; then
    printf '#!%s/bin/bash\nexec bash %q "$@"\n' "$PREFIX" "$copia_ferr" > "$bindir/portar"
    printf '#!%s/bin/bash\nexec bash %q --corrigir "$@"\n' "$PREFIX" "$copia_ferr" > "$bindir/correcao"
    printf '#!%s/bin/bash\nexec bash %q "$@"\n' "$PREFIX" "$copia_ferr" > "$bindir/portlans"
    chmod +x "$bindir/portar" "$bindir/correcao" "$bindir/portlans" 2>/dev/null || true
    echo "== Comandos instalados no Termux: portar (porta os jogos da pasta 1), correcao (le os logs da pasta 5) e portlans."
  fi
  return 0
}

portlans_init() {
  if ! mkdir -p "$PASTA_APK" "$BASE_PORTS" "$PASTA_PLUGINS" "$PASTA_PLUGINS_EXTRAS" \
       "$PASTA_LOG_FERRAMENTA" "$PASTA_CORRECAO" "$PASTA_PRONTAS" "$PASTA_SISTEMA" "$PASTA_MIDIA" 2>/dev/null; then
    echo "AVISO: nao consegui criar a pasta '$PORTLANS_DIR'. No Termux rode antes: termux-setup-storage"
    return 0
  fi
  [ -f "$PORTLANS_DIR/LEIA-ME.txt" ] || cat > "$PORTLANS_DIR/LEIA-ME.txt" << 'TXT'
PORTLANS RPGMAKER MV/MZ - versao 0.3 beta

O PortLans cria, a partir de uma copia SUA de um jogo RPG Maker MV/MZ (APK ou pasta),
um port de USO PESSOAL para o seu Anbernic/R36S (Knulli + pmjs), direto do celular pelo Termux.

USO PESSOAL: o port e para o seu aparelho, feito da sua copia. Nao distribua e nao envie ao
PortMaster. O PortLans nao inclui jogos, nao remove protecoes e nao descriptografa assets.

Comandos no Termux (criados sozinhos na primeira vez):
  portar     -> porta os jogos que estiverem na pasta 1
  correcao   -> le os logs da pasta 5 e prepara a correcao de cada jogo na pasta 6

PARA PORTAR UM JOGO
  1) Coloque o APK (ou a pasta do jogo) na pasta "1 - Coloque seu APK aqui".
  2) No Termux digite:  portar
  3) Copie o resultado da pasta "2 - Jogos portados" (pasta do jogo + arquivo .sh) para a pasta "ports" do aparelho.

SE O JOGO TRAVAR OU DER TELA PRETA
  1) No aparelho, abra a pasta do jogo e copie o arquivo "log.txt".
  2) Coloque esse log na pasta "5 - Correcao de jogo" (pode renomear, ex.: Nome do Jogo.txt).
  3) No Termux digite:  correcao
  4) Abra "6 - Correcoes prontas" > pasta com o nome do jogo > leia COMO_APLICAR.txt.
     Copie a pasta "www" de la para a pasta do jogo no aparelho (aceite substituir) e teste de novo.
  O PortLans tambem aprende com cada log, e os proximos ports ja saem sem o mesmo problema.

PASTAS
  1 - Coloque seu APK aqui ............ entrada (APK ou pasta do jogo)
  2 - Jogos portados .................. saida (o que vai para o aparelho)
  3 - Plugins injetados ................ copia dos plugins que o PortLans injeta; extras opcionais
  4 - Log do codigo (Termux) .......... registro de cada port feito
  5 - Correcao de jogo ................ coloque aqui os logs dos jogos
  6 - Correcoes prontas (por jogo) .... arquivos corrigidos + relatorio, uma pasta por jogo
  _sistema ............................ memoria do PortLans (nao precisa mexer)

Se os comandos nao funcionarem: bash portlans.sh --instalar-comandos
TXT
  [ -f "$PASTA_APK/LEIA-ME.txt" ] || printf '%s\n' \
    "Coloque aqui o APK do jogo (ou a pasta do jogo de PC com data/ e js/)." \
    "Depois digite no Termux: portar" \
    "Os itens ja portados sao movidos para a subpasta _ja_portados." > "$PASTA_APK/LEIA-ME.txt"
  [ -f "$BASE_PORTS/LEIA-ME.txt" ] || printf '%s\n' \
    "Aqui ficam os jogos portados: uma pasta por jogo + um arquivo .sh por jogo." \
    "Copie as duas coisas para a pasta ports do aparelho (Knulli). Uso pessoal: nao distribua." > "$BASE_PORTS/LEIA-ME.txt"
  [ -f "$PASTA_PLUGINS/LEIA-ME.txt" ] || printf '%s\n' \
    "Aqui o PortLans guarda uma copia dos plugins NM_Port*.js que injeta em cada port (so para voce ver)." \
    "Quer injetar um plugin seu em TODO port novo? Coloque o arquivo .js na subpasta" \
    "'Seus plugins extras (opcional)'. O PortLans copia e registra; plugins conhecidos por quebrar o pmjs sao recusados." > "$PASTA_PLUGINS/LEIA-ME.txt"
  [ -f "$PASTA_LOG_FERRAMENTA/LEIA-ME.txt" ] || printf '%s\n' \
    "Aqui ficam os logs do proprio PortLans (um por jogo portado). Mande-os a quem for ajudar se o port falhar." > "$PASTA_LOG_FERRAMENTA/LEIA-ME.txt"
  [ -f "$PASTA_CORRECAO/LEIA-ME.txt" ] || printf '%s\n' \
    "Coloque aqui os logs dos jogos (arquivo log.txt da pasta do jogo no aparelho; pode renomear: Jogo_X.txt)." \
    "Depois digite no Termux: correcao" \
    "A correcao pronta de cada jogo aparece na pasta 6. Logs lidos vao para _ja_lidos." \
    "Log cujo jogo nao esta na pasta 2 fica aqui ate o port existir." > "$PASTA_CORRECAO/LEIA-ME.txt"
  [ -f "$PASTA_PRONTAS/LEIA-ME.txt" ] || printf '%s\n' \
    "Aqui ficam as correcoes prontas, uma pasta por jogo (mesmo nome da pasta do jogo)." \
    "Em cada uma: COMO_APLICAR.txt (passo a passo), RELATORIO.txt (o que foi achado/feito)," \
    "a pasta www com os arquivos corrigidos para copiar no aparelho, e o log lido." \
    "Correcoes antigas do mesmo jogo vao para a subpasta _anteriores." > "$PASTA_PRONTAS/LEIA-ME.txt"
  if [ "$OPT_INSTALAR" -ne 1 ]; then instalar_comandos silencioso; fi
}

opts_repassar() {
  [ "$OPT_INTRO" -eq 1 ] && printf '%s\n' --intro
  [ "$OPT_DIAG" -eq 1 ] && printf '%s\n' --diag
  [ "$OPT_NO_WEBP" -eq 1 ] && printf '%s\n' --no-webp
  [ "$OPT_NO_RES" -eq 1 ] && printf '%s\n' --no-res
  [ "$OPT_SEM_ESTICAR" -eq 1 ] && printf '%s\n' --sem-esticar
  [ "$OPT_MZ_FONT" -eq 1 ] && printf '%s\n' --mz-font
  [ "$OPT_PNGQUANT" -eq 1 ] && printf '%s\n' --pngquant
  [ "$OPT_DIAG_PLUGINS" -eq 1 ] && printf '%s\n' --diag-plugins
  [ "$OPT_KEEP_APK_PLUGINS" -eq 1 ] && printf '%s\n' --keep-apk-plugins
  [ "$OPT_NO_GUARD" -eq 1 ] && printf '%s\n' --no-guard
  [ "$OPT_MZ_NATIVE" -eq 1 ] && printf '%s\n' --mz-native
  [ "$OPT_MZ_NATIVE" -eq 0 ] && printf '%s\n' --sem-mz-native
  [ -n "$OPT_TILE" ] && printf '%s\n' "--tile=$OPT_TILE"
  [ -n "$OPT_CG_SHIFT" ] && printf '%s\n' "--cg-shift=$OPT_CG_SHIFT"
  return 0
}

modo_automatico() {
  local item nome total=0 ok=0 falhas=0 opt
  local -a opts=()
  while IFS= read -r opt; do
    if [ -n "$opt" ]; then opts+=("$opt"); fi
  done < <(opts_repassar)
  mkdir -p "$PASTA_APK/_ja_portados" 2>/dev/null || true
  echo "== Modo automatico: portando tudo de: $PASTA_APK"
  for item in "$PASTA_APK"/*; do
    [ -e "$item" ] || continue
    nome=$(basename -- "$item")
    case "$nome" in _*|.*|LEIA-ME*) continue ;; esac
    if [ ! -d "$item" ] && [[ "${nome,,}" != *.apk ]]; then continue; fi
    total=$((total + 1))
    echo ">>> [$total] Portando: $nome"
    if bash "$0" "$item" "${opts[@]}"; then
      ok=$((ok + 1))
      mv -- "$item" "$PASTA_APK/_ja_portados/${nome}_$(date +%Y%m%d_%H%M%S)" 2>/dev/null || true
    else
      falhas=$((falhas + 1))
      echo ">>> FALHOU: $nome (fica na pasta 1; veja o log na pasta 4)"
    fi
  done
  if [ "$total" -eq 0 ]; then
    echo "Nada para portar. Coloque um APK (ou pasta de jogo) em: $PASTA_APK"
  else
    echo "== Fim: $ok portado(s), $falhas com falha. Resultado em: $BASE_PORTS"
  fi
  return 0
}

corrigir_pasta() {
  local f n=0 lidos=0 pend=0 rc nome
  mkdir -p "$PASTA_CORRECAO/_ja_lidos" 2>/dev/null || true
  echo "== Corrigindo a partir dos logs de: $PASTA_CORRECAO"
  for f in "$PASTA_CORRECAO"/*; do
    [ -f "$f" ] || continue
    nome=$(basename -- "$f")
    case "${nome,,}" in leia-me*) continue ;; *.txt|*.log) ;; *) continue ;; esac
    n=$((n + 1))
    echo ">>> Lendo log: $nome"
    rc=0
    py aplicar_log "$f" "" "${PORTLANS_JOBS:-4}" || rc=$?
    if [ "$rc" -eq 0 ]; then
      lidos=$((lidos + 1))
      mv -- "$f" "$PASTA_CORRECAO/_ja_lidos/$(date +%Y%m%d_%H%M%S)_$nome" 2>/dev/null || true
    else
      pend=$((pend + 1))
      echo ">>> Port deste log nao encontrado em '$BASE_PORTS'; o log fica aqui ate o port existir."
    fi
  done
  if [ "$n" -eq 0 ]; then
    echo "Nenhum log novo. Coloque o log.txt do jogo em: $PASTA_CORRECAO"
  else
    echo "== Fim: $lidos log(s) aplicado(s), $pend pendente(s)."
    echo "== Correcoes prontas por jogo em: $PASTA_PRONTAS  (leia COMO_APLICAR.txt dentro da pasta do jogo)"
  fi
  return 0
}

verificar_ambiente() {
  local falta=0 pyv
  ok()  { echo " [OK]       $*"; }
  nok() { echo " [FALTA]    $*"; falta=1; }
  opc() { echo " [OPCIONAL] $*"; }
  echo "== PortLans $PORTLANS_VERSAO: verificacao do ambiente =="
  if [ -n "${PREFIX:-}" ] && [[ "$PREFIX" == *com.termux* ]]; then
    ok "Termux detectado"
  else
    opc "nao parece Termux (tudo bem se estiver em um Linux/PC; use a variavel PORTLANS_DIR)"
  fi
  if [ -d /storage/emulated/0 ]; then
    if [ -w /storage/emulated/0 ]; then ok "acesso ao armazenamento do celular"
    else nok "sem acesso ao armazenamento -> rode: termux-setup-storage (e toque em Permitir)"; fi
  fi
  if command -v python3 >/dev/null 2>&1; then
    pyv="$(python3 -V 2>&1)"
    ok "python3 ($pyv)"
    if python3 -c "import PIL" 2>/dev/null; then
      ok "Pillow (biblioteca de imagens)"
      if python3 -c "import sys; from PIL import features; sys.exit(0 if features.check('webp') else 1)" 2>/dev/null; then
        ok "Pillow com suporte a WebP"
      else
        nok "Pillow sem suporte a WebP -> rode: pkg install libwebp python-pillow (ou: bash instalar.sh)"
      fi
    else
      nok "Pillow ausente -> rode: pkg install python-pillow (ou: bash instalar.sh)"
    fi
  else
    nok "python3 ausente -> rode: pkg install python (ou: bash instalar.sh)"
  fi
  if command -v dwebp >/dev/null 2>&1; then ok "dwebp (alternativa para converter .webp)"; else opc "dwebp ausente (so ajuda se o Pillow nao tiver WebP) -> pkg install libwebp"; fi
  if command -v pngquant >/dev/null 2>&1; then ok "pngquant"; else opc "pngquant ausente (so para a opcao --pngquant) -> pkg install pngquant"; fi
  if command -v ffmpeg >/dev/null 2>&1; then ok "ffmpeg (necessario para converter audio .m4a)"; else nok "ffmpeg ausente -> rode: pkg install ffmpeg"; fi
  if [ -d "$PORTLANS_DIR" ]; then ok "pasta do PortLans: $PORTLANS_DIR"; else opc "pasta do PortLans ainda nao criada (sera criada ao rodar: portlans)"; fi
  if [ -n "${PREFIX:-}" ] && [ -x "$PREFIX/bin/portar" ] && [ -x "$PREFIX/bin/correcao" ]; then
    ok "comandos portar / correcao instalados"
  else
    opc "comandos portar / correcao ainda nao instalados -> rode: bash portlans.sh --instalar-comandos"
  fi
  echo
  if [ "$falta" -eq 0 ]; then
    echo "Tudo certo! Coloque um APK na pasta 1 e digite: portar"
  else
    echo "Corrija os itens [FALTA] acima (o instalador faz isso: bash instalar.sh) e rode de novo: portlans --verificar"
  fi
  return "$falta"
}

# ----------------------------------------------------------------------------
# Atualizacao online: baixa o portlans.sh mais recente do GitHub e troca a copia
# usada pelos comandos portar / correcao / portlans. Faz backup antes e so troca
# se o arquivo baixado passar nas checagens. Nao mexe nos seus ports nem nos logs.
# ----------------------------------------------------------------------------
atualizar_online() {
  local url dest tmp novo_v atual_v maior resp bk
  url="${PORTLANS_URL_ATUALIZACAO:-https://raw.githubusercontent.com/yuki-bits/PortLans-RPGMAKER-MV-MZ/main/portlans.sh}"
  dest="$PASTA_SISTEMA/portlans_atual.sh"
  echo "== PortLans: procurando atualizacao (versao instalada: $PORTLANS_VERSAO)"
  if ! command -v curl >/dev/null 2>&1; then
    echo "ERRO: curl nao encontrado. Rode: pkg install curl"
    return 1
  fi
  if ! mkdir -p "$PASTA_SISTEMA/backup" 2>/dev/null; then
    echo "ERRO: nao consegui criar '$PASTA_SISTEMA'. Rode antes: termux-setup-storage"
    return 1
  fi
  tmp="$(mktemp "${TMPDIR:-/tmp}/portlans_novo_XXXXXX")" || { echo "ERRO: nao consegui criar arquivo temporario."; return 1; }
  if ! curl -fsSL --connect-timeout 15 --max-time 180 -o "$tmp" "$url"; then
    rm -f "$tmp"
    echo "ERRO: nao consegui baixar a atualizacao. Verifique a internet e tente de novo."
    return 1
  fi
  # checagens de seguranca antes de trocar qualquer coisa
  if [ "$(wc -c < "$tmp")" -lt 100000 ] || ! head -n 1 "$tmp" | grep -q '^#!'; then
    rm -f "$tmp"
    echo "ERRO: o arquivo baixado nao parece ser o portlans.sh (tamanho/formato inesperado). Nada foi alterado."
    return 1
  fi
  novo_v=$(grep -m1 '^PORTLANS_VERSAO=' "$tmp" | cut -d'"' -f2 || true)
  if [ -z "$novo_v" ]; then
    rm -f "$tmp"
    echo "ERRO: o arquivo baixado nao informa a versao. Nada foi alterado."
    return 1
  fi
  if ! bash -n "$tmp" 2>/dev/null; then
    rm -f "$tmp"
    echo "ERRO: o arquivo baixado tem erro de sintaxe. Nada foi alterado."
    return 1
  fi
  atual_v="$PORTLANS_VERSAO"
  if [ "$novo_v" = "$atual_v" ]; then
    rm -f "$tmp"
    echo "== Voce ja esta na versao mais recente ($atual_v)."
    return 0
  fi
  maior=$(printf '%s\n%s\n' "$atual_v" "$novo_v" | sort -V | tail -n 1)
  if [ "$maior" != "$novo_v" ]; then
    rm -f "$tmp"
    echo "== A versao do GitHub ($novo_v) e mais antiga que a sua ($atual_v). Nada foi alterado."
    return 0
  fi
  echo "== Nova versao encontrada: $novo_v (a sua: $atual_v)"
  read -r -p "   Atualizar agora? Um backup da versao atual sera guardado. [s/N] " resp || resp="n"
  case "$resp" in s|S|sim|SIM|y|Y) ;; *) rm -f "$tmp"; echo "== Cancelado. Nada foi alterado."; return 0 ;; esac
  if [ -f "$dest" ]; then
    bk="$PASTA_SISTEMA/backup/portlans_${atual_v}_$(date +%Y%m%d_%H%M%S).sh"
    cp -f -- "$dest" "$bk" 2>/dev/null && echo "   Backup guardado em: $bk"
  fi
  cp -f -- "$tmp" "$dest.novo" && mv -f -- "$dest.novo" "$dest" && chmod +x "$dest" 2>/dev/null || true
  rm -f "$tmp"
  if [ "$(grep -m1 '^PORTLANS_VERSAO=' "$dest" 2>/dev/null | cut -d'"' -f2)" = "$novo_v" ]; then
    echo "== PortLans atualizado para $novo_v. Seus ports e logs nao foram tocados."
    echo "   Para ver as novidades: https://github.com/yuki-bits/PortLans-RPGMAKER-MV-MZ/releases"
    echo "   Para voltar atras, copie o backup de volta para: $dest"
    return 0
  fi
  echo "ERRO: a troca nao foi confirmada. Se algo parecer errado, restaure o backup em '$PASTA_SISTEMA/backup'."
  return 1
}

if [ "$OPT_VERIFICAR" -eq 1 ]; then
  verificar_ambiente
  exit $?
fi

if [ "$OPT_ATUALIZAR" -eq 1 ]; then
  atualizar_online
  exit $?
fi

portlans_init

if [ "$OPT_INSTALAR" -eq 1 ]; then
  instalar_comandos
  exit 0
fi
if [ -z "$ENTRADA" ] && [ "$OPT_APLICAR_LOG" -eq 0 ] && [ "$OPT_CORRIGIR" -eq 0 ]; then
  MODO_AUTO=1
fi
if [ "$MODO_AUTO" -eq 1 ]; then
  modo_automatico
  exit 0
fi

if ! command -v python3 >/dev/null 2>&1; then
  echo "ERRO: python3 nao encontrado. Rode: bash instalar.sh   (ou: pkg install python)."
  exit 1
fi

# ----------------------------------------------------------------------------
# Bancada temporaria + biblioteca Python compartilhada
# ----------------------------------------------------------------------------
WORK="$(mktemp -d "$HOME/port_work_XXXXXX")"
trap 'rm -rf "$WORK"' EXIT
trap 'echo "[ERRO] Falha inesperada na linha $LINENO (comando: $BASH_COMMAND)"' ERR

export PYTHONIOENCODING="utf-8:replace"
export PYTHONPATH="$WORK${PYTHONPATH:+:$PYTHONPATH}"

cat > "$WORK/v3lib.py" << 'PYLIB'
#!/usr/bin/env python3
# -*- coding: utf-8 -*-
import json
import os
import re
import shutil
import subprocess
import sys
import zipfile
from concurrent.futures import ThreadPoolExecutor

ENCS = ("utf-8", "cp932", "cp949", "gb18030", "big5", "cp1251", "latin-1")

try:
    from PIL import Image
    Image.MAX_IMAGE_PIXELS = None
    HAS_PIL = True
except Exception:
    Image = None
    HAS_PIL = False


def resample_lanczos():
    try:
        return Image.Resampling.LANCZOS
    except AttributeError:
        return Image.LANCZOS


# ---------------------------------------------------------------- utilidades
class Barra:
    """Barra de progresso verde/vermelho; atualiza a cada 10%."""

    def __init__(self, total, rotulo=""):
        self.total = total
        self.rotulo = rotulo
        self.ultimo = -1
        self.tty = sys.stdout.isatty()

    def passo(self, feito):
        if self.total <= 0:
            return
        pct = int(100 * feito / self.total)
        marca = pct // 10
        if marca == self.ultimo and feito < self.total:
            return
        self.ultimo = marca
        cheios = int(round(10 * feito / self.total))
        barra = "\U0001F7E9" * cheios + "\U0001F7E5" * (10 - cheios)
        linha = "      %s%s %3d%% (%d/%d)" % (self.rotulo, barra, pct, feito, self.total)
        if self.tty:
            sys.stdout.write("\r" + linha + ("\n" if feito >= self.total else ""))
        else:
            sys.stdout.write(linha + "\n")
        sys.stdout.flush()


def ler_texto_enc(caminho):
    raw = open(caminho, "rb").read()
    if raw.startswith(b"\xef\xbb\xbf"):
        return raw.decode("utf-8-sig"), "utf-8-sig"
    for enc in ENCS:
        try:
            return raw.decode(enc), enc
        except UnicodeDecodeError:
            continue
    return raw.decode("utf-8", errors="replace"), "utf-8"


def ler_texto(caminho):
    return ler_texto_enc(caminho)[0]


def _pular_string(s, i, aspa):
    """i aponta para a aspa de abertura; devolve indice da aspa de fechamento."""
    n = len(s)
    j = i + 1
    while j < n:
        if s[j] == "\\":
            j += 2
            continue
        if s[j] == aspa:
            return j
        j += 1
    return n - 1


def _fim_array(txt, ini):
    """ini aponta para '['; devolve o indice do ']' correspondente (ou -1)."""
    n = len(txt)
    prof = 0
    i = ini
    while i < n:
        c = txt[i]
        if c in "\"'":
            i = _pular_string(txt, i, c)
        elif c == "/" and txt[i:i + 2] == "//":
            j = txt.find("\n", i)
            i = n if j < 0 else j
        elif c == "/" and txt[i:i + 2] == "/*":
            j = txt.find("*/", i + 2)
            i = n if j < 0 else j + 1
        elif c == "[":
            prof += 1
        elif c == "]":
            prof -= 1
            if prof == 0:
                return i
        i += 1
    return -1


def _limpar_json(s):
    """Remove comentarios e virgulas sobrando, sem mexer dentro de strings."""
    out = []
    i = 0
    n = len(s)
    while i < n:
        c = s[i]
        if c == '"':
            j = _pular_string(s, i, '"')
            out.append(s[i:j + 1])
            i = j + 1
            continue
        if c == "/" and s[i:i + 2] == "//":
            j = s.find("\n", i)
            i = n if j < 0 else j
            continue
        if c == "/" and s[i:i + 2] == "/*":
            j = s.find("*/", i + 2)
            i = n if j < 0 else j + 2
            continue
        out.append(c)
        i += 1
    s2 = "".join(out)
    res = []
    i = 0
    n = len(s2)
    while i < n:
        c = s2[i]
        if c == '"':
            j = _pular_string(s2, i, '"')
            res.append(s2[i:j + 1])
            i = j + 1
            continue
        if c == ",":
            k = i + 1
            while k < n and s2[k] in " \t\r\n":
                k += 1
            if k < n and s2[k] in "]}":
                i += 1
                continue
        res.append(c)
        i += 1
    return "".join(res)


def localizar_plugins(txt):
    m = re.search(r"\$plugins\s*=\s*\[", txt)
    if not m:
        return None
    ini = m.end() - 1
    fim = _fim_array(txt, ini)
    if fim < 0:
        return None
    return ini, fim


def lista_de_texto(bruto):
    arr = None
    try:
        arr = json.loads(bruto)
    except Exception:
        try:
            arr = json.loads(_limpar_json(bruto))
        except Exception:
            arr = None
    if arr is None:
        arr = []
        padrao = r'"name"\s*:\s*"((?:[^"\\]|\\.)*)"\s*,\s*"status"\s*:\s*(true|false)'
        for nome, st in re.findall(padrao, bruto):
            try:
                nome = json.loads('"' + nome + '"')
            except Exception:
                pass
            arr.append({"name": nome, "status": st == "true"})
    return [x for x in arr if isinstance(x, dict)]


def carregar_plugins(www):
    """Devolve (lista, ok). Le plugins.js e, se vazio, data/Plugins.json."""
    p_js = os.path.join(www, "js", "plugins.js")
    p_json = os.path.join(www, "data", "Plugins.json")
    lista = []
    ok = False
    if os.path.isfile(p_js):
        txt = ler_texto(p_js)
        loc = localizar_plugins(txt)
        if loc:
            lista = lista_de_texto(txt[loc[0]:loc[1] + 1])
            ok = True
    if not any(x.get("status") for x in lista) and os.path.isfile(p_json):
        try:
            txt = ler_texto(p_json)
            alt = lista_de_texto(txt.strip())
            if alt:
                lista = alt
                ok = True
        except Exception:
            pass
    return lista, ok


def renomear_ci(pai, padrao, eh_dir=True):
    """Garante a grafia exata 'padrao' em 'pai' (seguro em FS sem case)."""
    try:
        nomes = os.listdir(pai)
    except OSError:
        return "ausente"
    if padrao in nomes:
        return "ok"
    cand = [n for n in nomes
            if n.lower() == padrao.lower()
            and os.path.isdir(os.path.join(pai, n)) == eh_dir]
    if not cand:
        return "ausente"
    if len(cand) > 1:
        return "conflito"
    tmp = os.path.join(pai, ".__ren_" + padrao)
    os.rename(os.path.join(pai, cand[0]), tmp)
    os.rename(tmp, os.path.join(pai, padrao))
    return "renomeado"


# --------------------------------------------------------------- 1. origem
def _eh_apk(path):
    if not os.path.isfile(path):
        return False
    if path.lower().endswith(".apk"):
        return True
    try:
        if not zipfile.is_zipfile(path):
            return False
        with zipfile.ZipFile(path) as z:
            nomes = z.namelist()
            return any(n.startswith("assets/www/") for n in nomes) or "AndroidManifest.xml" in nomes
    except Exception:
        return False


def achar_apk(entrada):
    if os.path.isfile(entrada):
        return entrada if _eh_apk(entrada) else None
    if os.path.isdir(entrada):
        base = os.path.abspath(entrada)
        for root, dirs, files in os.walk(base):
            prof = root[len(base):].count(os.sep)
            if prof > 2:
                dirs[:] = []
                continue
            dirs.sort()
            for f in sorted(files):
                fp = os.path.join(root, f)
                if _eh_apk(fp):
                    return fp
    return None


def achar_www(base, prof_max=4):
    base = os.path.abspath(base)
    melhor = None
    for root, dirs, files in os.walk(base):
        prof = root[len(base):].count(os.sep)
        if prof > prof_max:
            dirs[:] = []
            continue
        dirs.sort()
        low = {d.lower(): d for d in dirs}
        if "data" in low and "js" in low:
            try:
                jsn = {n.lower() for n in os.listdir(os.path.join(root, low["js"]))}
            except OSError:
                jsn = set()
            if jsn & {"rpg_core.js", "rmmz_core.js"}:
                return root
            if melhor is None:
                melhor = root
    return melhor


def cmd_origem(entrada):
    apk = achar_apk(entrada)
    if apk:
        print("APK\t" + apk)
        return
    if os.path.isdir(entrada):
        w = achar_www(entrada)
        if w:
            print("WWW\t" + w)
            return
    print("NONE\t")


def decodificar_nome_zip(info):
    nome = info.filename
    if info.flag_bits & 0x800:
        return nome
    if all(ord(c) < 128 for c in nome):
        return nome
    try:
        raw = nome.encode("cp437")
    except UnicodeEncodeError:
        return nome
    for enc in ("utf-8", "cp932", "cp949", "gb18030", "big5", "cp1251", "cp437"):
        try:
            return raw.decode(enc)
        except UnicodeDecodeError:
            continue
    return nome


def cmd_extrair_apk(apk_path, out_dir):
    out_dir = os.path.abspath(out_dir)
    try:
        z = zipfile.ZipFile(apk_path, "r")
    except Exception as e:
        print("ERRO: nao foi possivel abrir o APK (%s)." % e)
        sys.exit(1)
    with z:
        entradas = []
        for info in z.infolist():
            nome = decodificar_nome_zip(info).replace("\\", "/")
            if nome.startswith("assets/www/") and not nome.endswith("/"):
                entradas.append((info, nome))
        if not entradas:
            print("ERRO: Pasta assets/www/ nao encontrada dentro do APK (nao e um jogo RPG Maker MV/MZ empacotado como APK).")
            print("      O PortLans suporta apenas RPG Maker MV e MZ.")
            sys.exit(1)
        nomes_apk = {n for _, n in entradas}
        if not ({"assets/www/js/rpg_core.js", "assets/www/js/rmmz_core.js"} & nomes_apk) \
                and os.environ.get("PORTLANS_FORCAR") != "1":
            print("ERRO: este APK nao parece ser RPG Maker MV/MZ (js/rpg_core.js / js/rmmz_core.js ausentes em assets/www).")
            print("      O PortLans suporta apenas RPG Maker MV e MZ. Para ignorar esta checagem: PORTLANS_FORCAR=1")
            sys.exit(1)
        barra = Barra(len(entradas), "APK ")
        vistos = {}
        colisoes = 0
        feitos = 0
        for info, nome in entradas:
            rel = nome[len("assets/www/"):]
            feitos += 1
            if not rel or rel.startswith("/") or ".." in rel.split("/"):
                barra.passo(feitos)
                continue
            alvo = os.path.abspath(os.path.join(out_dir, rel))
            if not alvo.startswith(out_dir + os.sep):
                barra.passo(feitos)
                continue
            low = rel.lower()
            if low in vistos and vistos[low] != rel:
                colisoes += 1
            vistos[low] = rel
            os.makedirs(os.path.dirname(alvo), exist_ok=True)
            with z.open(info) as src, open(alvo, "wb") as dst:
                shutil.copyfileobj(src, dst, 1024 * 1024)
            barra.passo(feitos)
    print("      Extraidos %d arquivos limpos de assets/www/" % len(entradas))
    if colisoes:
        print("      AVISO: %d colisoes de maiusculas/minusculas detectadas no APK." % colisoes)


# ---------------------------------------------------------- 2. normalizacao
IMG_SUB = ("animations", "battlebacks1", "battlebacks2", "characters", "enemies", "faces",
           "parallaxes", "pictures", "sv_actors", "sv_enemies", "system", "tilesets",
           "titles1", "titles2")
AUD_SUB = ("bgm", "bgs", "me", "se")
TOP_DIRS = ("js", "data", "img", "audio", "fonts", "movies", "icon", "css", "effects")


def cmd_normalizar(www):
    alterados = []
    conflitos = []

    def tentar(pai, nome, eh_dir=True):
        r = renomear_ci(pai, nome, eh_dir)
        if r == "renomeado":
            alterados.append(os.path.relpath(os.path.join(pai, nome), www))
        elif r == "conflito":
            conflitos.append(os.path.relpath(os.path.join(pai, nome), www))

    for d in TOP_DIRS:
        tentar(www, d)
    tentar(www, "index.html", False)
    for sub in IMG_SUB:
        tentar(os.path.join(www, "img"), sub)
    for sub in AUD_SUB:
        tentar(os.path.join(www, "audio"), sub)
    tentar(os.path.join(www, "js"), "plugins")
    tentar(os.path.join(www, "js"), "libs")
    tentar(os.path.join(www, "js"), "plugins.js", False)

    if alterados:
        print("      Normalizados para minusculo (%d): %s" % (len(alterados), ", ".join(alterados[:8])))
    else:
        print("      Nomes padrao ja estavam em minusculo (ok).")
    if conflitos:
        print("      AVISO: itens duplicados por caixa em %s (resolva manualmente)." % ", ".join(conflitos[:5]))


# -------------------------------------------------------------- 4. webp/ram
def _png_ok(caminho, dims_esperadas=None):
    """Valida um PNG abrindo-o de verdade. Retorna (ok, motivo)."""
    try:
        if not HAS_PIL:
            return (os.path.isfile(caminho) and os.path.getsize(caminho) > 0, "sem PIL")
        with Image.open(caminho) as im:
            im.verify()
        with Image.open(caminho) as im:
            w, h = im.size
        if dims_esperadas and (w, h) != dims_esperadas:
            return (False, "dimensoes %dx%d != %dx%d" % (w, h, dims_esperadas[0], dims_esperadas[1]))
        return (True, "")
    except Exception as e:
        return (False, str(e))


def cmd_webp(img_dir, jobs):
    webps = []
    for root, _, files in os.walk(img_dir):
        for f in files:
            if f.lower().endswith(".webp"):
                webps.append(os.path.join(root, f))
    if not webps:
        print("      Nenhum arquivo .webp encontrado em img/ (ok).")
        return
    dwebp = shutil.which("dwebp")
    if not HAS_PIL and not dwebp:
        print("      AVISO: %d arquivos .webp encontrados, mas nem Pillow nem dwebp estao instalados." % len(webps))
        return

    def converter(src):
        dst = os.path.splitext(src)[0] + ".png"
        try:
            dims_src = None
            if HAS_PIL:
                try:
                    with Image.open(src) as im:
                        dims_src = im.size
                except Exception:
                    dims_src = None

            if os.path.isfile(dst):
                ok, motivo = _png_ok(dst, dims_src)
                if ok:
                    os.remove(src)
                    return True, None
                return False, "%s: PNG existente invalido (%s); WebP preservado" % (os.path.basename(src), motivo)

            if HAS_PIL:
                with Image.open(src) as im:
                    im.convert("RGBA").save(dst, "PNG", optimize=True)
            else:
                subprocess.run([dwebp, src, "-o", dst], check=True,
                               stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)

            ok, motivo = _png_ok(dst, dims_src)
            if ok:
                os.remove(src)
                return True, None

            try:
                if os.path.isfile(dst):
                    os.remove(dst)
            except OSError:
                pass
            return False, "%s: PNG gerado invalido (%s); WebP preservado" % (os.path.basename(src), motivo)
        except Exception as e:
            try:
                if os.path.isfile(dst) and not _png_ok(dst)[0]:
                    os.remove(dst)
            except OSError:
                pass
            return False, "%s: %s (WebP preservado)" % (os.path.basename(src), e)

    barra = Barra(len(webps), "webp->png ")
    ok = 0
    falhas = []
    feitos = 0
    with ThreadPoolExecutor(max_workers=max(1, jobs)) as ex:
        for sucesso, erro in ex.map(converter, webps):
            feitos += 1
            if sucesso:
                ok += 1
            else:
                falhas.append(erro)
            barra.passo(feitos)
    print("      Convertidos %d/%d arquivos .webp para .png com sucesso." % (ok, len(webps)))
    for e in falhas[:5]:
        print("      AVISO: falha ao converter %s" % e)
    if len(falhas) > 5:
        print("      AVISO: +%d falhas omitidas." % (len(falhas) - 5))


def cmd_limpar_webp(www):
    """Se o core (rpg_core.js / rmmz_core.js) ainda cita '.webp', aponta para '.png'.
    So age quando encontra; guarda backup .webp.bak; nao toca em nada mais."""
    achou = False
    for nome in ("rpg_core.js", "rmmz_core.js"):
        p = os.path.join(www, "js", nome)
        if not os.path.isfile(p):
            continue
        txt, enc = ler_texto_enc(p)
        n = len(re.findall(r"\.webp", txt, flags=re.I))
        if not n:
            continue
        achou = True
        bak = p + ".webp.bak"
        if not os.path.isfile(bak):
            shutil.copy2(p, bak)
        novo = re.sub(r"\.webp", ".png", txt, flags=re.I)
        with open(p, "w", encoding=enc, newline="") as f:
            f.write(novo)
        print("      Limpador WebP: %d referencia(s) '.webp' -> '.png' em js/%s (backup: %s.webp.bak)." % (n, nome, nome))
    if not achou:
        print("      Limpador WebP: core sem referencias a .webp (nada a fazer).")


def cmd_pngquant(img_dir, jobs):
    """Otimiza PNGs de fundos/CGs com pngquant (se instalado), poupando UI/tiles/sprites."""
    pq = shutil.which("pngquant")
    if not pq:
        print("      [--pngquant] pngquant nao encontrado no sistema (Termux: pkg install pngquant); etapa pulada.")
        return
    alvos_pastas = ("pictures", "parallaxes", "titles1", "titles2", "battlebacks1", "battlebacks2")
    pngs = []
    for pasta in alvos_pastas:
        base = os.path.join(img_dir, pasta)
        if not os.path.isdir(base):
            continue
        for root, _, files in os.walk(base):
            for f in files:
                if f.lower().endswith(".png"):
                    pngs.append(os.path.join(root, f))
    if not pngs:
        print("      [--pngquant] Nenhum PNG elegivel encontrado nas pastas de fundo/CG.")
        return

    def otimizar(src):
        try:
            antes = os.path.getsize(src)
            res = subprocess.run(
                [pq, "--quality=82-98", "--speed", "3", "--skip-if-larger", "--force", "--ext", ".png", src],
                stdout=subprocess.DEVNULL,
                stderr=subprocess.DEVNULL,
            )
            if res.returncode in (0, 98, 99) and _png_ok(src)[0]:
                depois = os.path.getsize(src)
                return True, max(0, antes - depois)
            return False, 0
        except Exception:
            return False, 0

    barra = Barra(len(pngs), "pngquant ")
    feitos = 0
    otimizados = 0
    economizado = 0
    with ThreadPoolExecutor(max_workers=max(1, jobs)) as ex:
        for ok, delta in ex.map(otimizar, pngs):
            feitos += 1
            if ok:
                otimizados += 1
                economizado += delta
            barra.passo(feitos)
    print("      [--pngquant] Processados %d/%d PNGs (economia total: %.2f MB)." % (otimizados, len(pngs), economizado / (1024 * 1024)))


# --------------------------------------------------------------- 5. config
def _resolucao_sistema(sys_path, no_res):
    """Devolve (width, height) efetivos para pmjs.config.json."""
    if not no_res:
        return 800, 600
    if sys_path and os.path.isfile(sys_path):
        try:
            data = json.loads(ler_texto(sys_path))
            if isinstance(data, dict):
                adv = data.get("advanced") if isinstance(data.get("advanced"), dict) else {}
                w = adv.get("screenWidth") or data.get("screenWidth")
                h = adv.get("screenHeight") or data.get("screenHeight")
                if isinstance(w, int) and isinstance(h, int) and w > 0 and h > 0:
                    return w, h
        except Exception:
            pass
    return 800, 600


def cmd_pmjs_config(cfg_path, no_res, sys_path="", native="0"):
    """Gera pmjs.config.json oficial (memoryReducer + ASTC/LZ4 no 1o boot do console)."""
    if native == "1":
        w, h = 640, 480
    else:
        w, h = _resolucao_sistema(sys_path, no_res == "1")
    cfg = {
        "display": {
            "width": w,
            "height": h,
        },
        "disableOptimizations": False,
        "memoryReducer": True,
        "assetPreparation": {
            "astc": True,
            "losslessPrefixes": [
                "img/system/",
                "img/tilesets/",
                "img/characters/",
                "img/faces/",
                "img/pictures/",
                "img/spines/",
            ],
            "pageCodec": "lz4",
            "workspaceBytes": 268435456,
        },
    }
    with open(cfg_path, "w", encoding="utf-8", newline="\n") as f:
        json.dump(cfg, f, ensure_ascii=False, indent=2)
        f.write("\n")
    print(
        "      pmjs.config.json gerado (%dx%d | memoryReducer=True | astc=True | lossless=system/tilesets/characters/faces/pictures/spines | pageCodec=lz4 | workspace=256MiB)."
        % (w, h)
    )


def cmd_pacote(pkg_path, nome, no_res):
    janela = {"title": nome, "toolbar": False}
    if not no_res:
        janela["width"] = 800
        janela["height"] = 600
    pkg = {
        "name": nome,
        "main": "www/index.html",
        "js-flags": "--expose-gc --optimize-for-size",
        "chromium-args": "--disable-dev-shm-usage --ignore-gpu-blocklist --enable-gpu-rasterization --disable-background-timer-throttling",
        "window": janela,
    }
    with open(pkg_path, "w", encoding="utf-8", newline="\n") as f:
        json.dump(pkg, f, ensure_ascii=False, indent=2)
        f.write("\n")

def cmd_sistema(p, eng, no_res, mz_font, native="0"):
    try:
        data = json.loads(ler_texto(p))
    except Exception as e:
        print("      AVISO: Nao foi possivel ler System.json (%s)." % e)
        return
    if not isinstance(data, dict):
        print("      AVISO: System.json com formato inesperado.")
        return
    if data.get("hasEncryptedImages") or data.get("hasEncryptedAudio"):
        print("      AVISO CRITICO: System.json indica criptografia ativa (hasEncryptedImages/Audio = true)!")
    mudou = False
    adv = data.get("advanced")
    if native is True or native == "1":
        if "screenWidth" in data: data["screenWidth"] = 640; mudou = True
        if "screenHeight" in data: data["screenHeight"] = 480; mudou = True
        if isinstance(adv, dict):
            adv["screenWidth"] = 640
            adv["screenHeight"] = 480
            adv["uiAreaWidth"] = 640
            adv["uiAreaHeight"] = 480
            mudou = True
        print("      [MZ NATIVO] System.json ajustado para 640x480 (escala 1:1).")
    elif no_res:
        print("      [--no-res] Resolucao do System.json mantida como veio.")
    else:
        if "screenWidth" in data:
            data["screenWidth"] = 800
            mudou = True
        if "screenHeight" in data:
            data["screenHeight"] = 600
            mudou = True
        if isinstance(adv, dict):
            adv["screenWidth"] = 800
            adv["screenHeight"] = 600
            adv["uiAreaWidth"] = 800
            adv["uiAreaHeight"] = 600
            mudou = True
        if mudou:
            print("      System.json atualizado para 800x600 (modo %s)." % eng)
        else:
            print("      System.json verificado (resolucao controlada pelo core/plugins %s)." % eng)
    if mz_font:
        fs = adv.get("fontSize") if isinstance(adv, dict) else None
        if isinstance(fs, (int, float)) and not isinstance(fs, bool) and fs > 0:
            novo = int(round(fs * 1.2))
            adv["fontSize"] = novo
            mudou = True
            print("      [--mz-font] Fonte aumentada em 20%%: %s -> %s." % (fs, novo))
        else:
            print("      [--mz-font] Este jogo nao suporta (sem advanced.fontSize no System.json): fonte padrao do jogo mantida.")
    if mudou:
        with open(p, "w", encoding="utf-8", newline="") as f:
            json.dump(data, f, ensure_ascii=False)


def _strip_js_comments(code):
    """Remove comentarios // e /* */ via maquina de estados sem alterar strings ou regex."""
    out = []
    n = len(code)
    i = 0
    state = "NORMAL"
    in_char_class = False
    prev_sig = ""
    prev_word = ""

    def is_regex_allowed(ch, word):
        if word in ("return", "typeof", "void", "delete", "throw", "in", "instanceof", "new", "case", "else"):
            return True
        return ch in ("", "(", ",", "=", ":", "[", "!", "&", "|", "?", "{", "}", ";", "~", "^", "+", "-", "*", "%", "<", ">", "\n")

    while i < n:
        c = code[i]
        nxt = code[i + 1] if i + 1 < n else ""
        if state == "NORMAL":
            if c == "/" and nxt == "/":
                state = "LINE_COMMENT"
                i += 2
                continue
            if c == "/" and nxt == "*":
                state = "BLOCK_COMMENT"
                i += 2
                continue
            if c == "'":
                state = "SINGLE"
                out.append(c)
                prev_sig = c
                prev_word = ""
            elif c == '"':
                state = "DOUBLE"
                out.append(c)
                prev_sig = c
                prev_word = ""
            elif c == "`":
                state = "TEMPLATE"
                out.append(c)
                prev_sig = c
                prev_word = ""
            elif c == "/" and is_regex_allowed(prev_sig, prev_word):
                state = "REGEX"
                in_char_class = False
                out.append(c)
                prev_sig = c
                prev_word = ""
            else:
                out.append(c)
                if c.isalnum() or c in ("_", "$"):
                    prev_word += c
                    prev_sig = c
                elif c in (" ", "\t", "\r"):
                    pass
                elif c == "\n":
                    prev_sig = "\n"
                else:
                    prev_word = ""
                    prev_sig = c
            i += 1
        elif state == "LINE_COMMENT":
            if c == "\n":
                state = "NORMAL"
                out.append(c)
                prev_sig = "\n"
            i += 1
        elif state == "BLOCK_COMMENT":
            if c == "*" and nxt == "/":
                state = "NORMAL"
                i += 2
            else:
                if c == "\n":
                    out.append(c)
                i += 1
        elif state == "SINGLE":
            out.append(c)
            if c == "\\" and i + 1 < n:
                out.append(nxt)
                i += 2
                continue
            if c == "'":
                state = "NORMAL"
            i += 1
        elif state == "DOUBLE":
            out.append(c)
            if c == "\\" and i + 1 < n:
                out.append(nxt)
                i += 2
                continue
            if c == '"':
                state = "NORMAL"
            i += 1
        elif state == "TEMPLATE":
            out.append(c)
            if c == "\\" and i + 1 < n:
                out.append(nxt)
                i += 2
                continue
            if c == "`":
                state = "NORMAL"
            i += 1
        elif state == "REGEX":
            out.append(c)
            if c == "\n":
                state = "NORMAL"
                prev_sig = "\n"
                i += 1
                continue
            if c == "\\" and i + 1 < n:
                out.append(nxt)
                i += 2
                continue
            if c == "[":
                in_char_class = True
            elif c == "]" and in_char_class:
                in_char_class = False
            elif c == "/" and not in_char_class:
                state = "NORMAL"
            i += 1
    return "".join(out)


def _assinatura_em_contexto_executavel(linha):
    """True se a linha parece executar a API, nao apenas testar/observar."""
    baixa = linha.lower()
    marcadores_mortos = (
        "typeof ",
        "!== undefined",
        "=== undefined",
        "!= undefined",
        "== undefined",
        "!== 'undefined'",
        "=== 'undefined'",
        '!== "undefined"',
        '=== "undefined"',
        ".hasownproperty",
        "try {",
        "catch(",
        "catch (",
    )
    for m in marcadores_mortos:
        if m in baixa:
            return False
    return True


# Wrappers de APK de terceiros: nomes guardados apenas como hash (sha1 do identificador normalizado:
# minusculas, sem '_' nem pontuacao), para detectar sem listar nomes de distribuidores no codigo.
_WRAPPER_HASHES = frozenset(('a8d7659c1f4e25291f771c238331309e7634b2d1', 'acf813ef916c9459e0f155ca62159f68241646a7', 'f4de2a0b0aabdafab70273ef2e07e08dde8bf106'))
_WRAPPER_PREFIXO = '9f791357c060bf93c159a7b5100806fd19bda81f'
# Bloqueios exatos: chave = sha1 do nome normalizado (sem nomes de plugins de terceiros no codigo).
_BLOQ_HASH = {
    "1f72d15bc7a0a62d1f62a5042c26a721d01f3011": "loader WebP mobile incompatível com pmjs",
    "44c45a22622e56e7fb2ed71177434da7a4b5ee34": "ponte nativa de gravação Android APK",
    "383f0cff53af702d561cb2fa70b2d03072c34ccf": "pré-carregador massivo (congela mapas em 1 GB RAM)",
    "84fc7463ce201dbc8b24d0736d0fda546d15ab0a": "pré-carregador massivo (risco de RAM no H700)",
    "3b756e0c5b1448b8aeb2bd102a4021f86ea23042": "gestor de cache incompatível/pesado no H700",
    "514841fe62bd0bdeeb1416aac1e8d4bf70ff9090": "gravador de tela (MediaRecorder) inexistente no pmjs; derruba o boot",
    "3d2abc1c3846575fc49e87d9129a7f6d3c7abd73": "redefine Image.prototype.src, que o pmjs já define (falha no setup)",
    "f6a404960e2621225114123f04d970ad1261422a": "varre www/img, inexistente no pmjs (ENOENT no boot)",
    # Correcoes de 29/11 (logs): desativados JA na geracao do port, sem precisar de 'correcao'.
    "ba09d00832b8d2071bdbb7aa985c63cb92f7ac75": "override de Sprite._renderWebGL: pmjs recusa a capacidade nativa e derruba o loop",
    "dffde9d910d13bf27a4969c3105486a76b7a65dd": "redefine AudioManager.createBufferWithAnalyser e derruba o loop",
    "1fffbf14b6aace9ea8bbb494cacd3a5195d462ed": "usa img.dataset do DOM do pmjs (erro por quadro e watchdog)",
}
_HASH_CACHE_TERCEIROS = "ca9b84c195ebeb786fc36ed51a06f681c4854b46"
_NOTA_TELA_HASH = frozenset(("ec179323d9003aa24ccffe3ce2815c767f7ec63f", "4d984abda39d6ff4464fab926ec596a43abe2ca1", "c75c70b0a7ffaf6ccf3cbc75ea011014713947b9", "f0894ebd27720a7d478f99c0b322fcb31a9a4ecd"))
_HASH_VARREDURA = frozenset(("ee4260c0e0dfdbb790f2866eee36748514e3d0e4",))


def _hash_id(s):
    import hashlib
    return hashlib.sha1(re.sub(r"[^a-z0-9]", "", s.lower()).encode()).hexdigest()


def _hash_prefixo(low):
    import hashlib
    return hashlib.sha1(low[:3].encode()).hexdigest()


def _wrapper_tokens_em(texto_js, hashes=None):
    """Identificadores do JS cujo nome (inteiro ou trecho camelCase/snake_case) casa com _WRAPPER_HASHES."""
    import hashlib
    hashes = _WRAPPER_HASHES if hashes is None else hashes
    achados = set()
    for tok in set(re.findall(r"[A-Za-z_][A-Za-z0-9_]{5,60}", texto_js)):
        partes = [p for p in re.split(r"_+|(?<=[a-z0-9])(?=[A-Z])|(?<=[A-Z])(?=[A-Z][a-z])", tok) if p][:8]
        for i in range(len(partes)):
            acc = ""
            for j in range(i, len(partes)):
                acc += partes[j].lower()
                if len(acc) > 30:
                    break
                if hashlib.sha1(acc.encode()).hexdigest() in hashes:
                    achados.add(tok)
    return achados


def _classificar_plugin(nome, pdir):
    """Devolve (acao, assinatura, motivo). acao in ('DESATIVAR', 'AVISAR', 'OK')."""
    low = nome.strip().lower()
    # Plugins do proprio PortLans nunca passam pela heuristica de plugins APK externos.
    if low.startswith("nm_port"):
        return ("OK", "", "plugin interno do PortLans; preservado")
    if not low or set(low) <= {"-", "_", "=", "*"}:
        return ("OK", "", "")

    if _hash_id(low) in _BLOQ_HASH:
        return ("DESATIVAR", nome, _BLOQ_HASH[_hash_id(low)])
    if _hash_id(low) in _WRAPPER_HASHES or _hash_prefixo(low) == _WRAPPER_PREFIXO:
        return ("DESATIVAR", nome, "suíte/splash de wrapper de APK (mobile) incompatível com pmjs")

    extra = _blocklist_extra().get(low)
    if extra and len(extra.get("jogos", [])) >= 2:
        return ("DESATIVAR", nome, "bloqueado pelos logs de %d jogos: %s" % (len(extra["jogos"]), extra.get("motivo", "")))

    for pedaco, motivo in (("screenmovie", "gravador de tela indisponível no pmjs"),
                           ("screenrecord", "gravador de tela indisponível no pmjs")):
        if pedaco in low:
            return ("DESATIVAR", nome, motivo)

    if _hash_id(low) == _HASH_CACHE_TERCEIROS:
        return ("AVISAR", nome, "cache de imagens de terceiros (mantido ativo por segurança; desativar pode travar diálogos)")

    js_path = os.path.join(pdir, nome + ".js")
    if not os.path.isfile(js_path) and os.path.isdir(pdir):
        for fn in os.listdir(pdir):
            if fn.lower() == (nome + ".js").lower():
                js_path = os.path.join(pdir, fn)
                break

    if not os.path.isfile(js_path):
        return ("OK", "", "")

    try:
        raw_js = open(js_path, "r", encoding="utf-8", errors="ignore").read()
    except OSError:
        return ("OK", "", "")

    clean_js = _strip_js_comments(raw_js)

    assinaturas_bloqueantes = (
        ("window.Android", "chamada direta à ponte WebView Android"),
        ("AndroidInterface", "interface nativa Android APK"),
        ("file:///android_asset/", "caminho interno exclusivo de pacote APK"),
        ("AndroidNativeSave", "ponte nativa de save Android"),
        ("cordova.exec(", "invocação nativa Cordova"),
        ("Capacitor.Plugins", "invocação de plugin nativo Capacitor"),
        ("GooglePlayBilling", "API de faturação Google Play"),
        ("MediaRecorder", "gravação de tela via MediaRecorder (indisponível no pmjs)"),
        ("Object.defineProperty(Image.prototype", "redefine Image.prototype (conflita com o pmjs)"),
    )
    toks_varredura = _wrapper_tokens_em(clean_js, _HASH_VARREDURA)
    if toks_varredura and any(any(t in ln for t in toks_varredura) and _assinatura_em_contexto_executavel(ln) for ln in clean_js.splitlines()):
        return ("DESATIVAR", nome, "varredura de www/img incompatível com o pmjs")
    for sig, desc in assinaturas_bloqueantes:
        if sig not in clean_js:
            continue
        alguma_ativa = False
        for ln in clean_js.splitlines():
            if sig in ln and _assinatura_em_contexto_executavel(ln):
                alguma_ativa = True
                break
        if alguma_ativa:
            return ("DESATIVAR", sig, desc)

    achados_wrapper = _wrapper_tokens_em(clean_js)
    if achados_wrapper:
        for ln in clean_js.splitlines():
            if any(t in ln for t in achados_wrapper) and _assinatura_em_contexto_executavel(ln):
                return ("DESATIVAR", "wrapper-apk", "assinatura de wrapper de APK (mobile) incompatível com pmjs")

    assinaturas_informativas = ("cordova", "Capacitor", "AndroidBridge")
    for sig in assinaturas_informativas:
        if sig in clean_js:
            return ("AVISAR", sig, "menção genérica a API mobile/Android (mantido ativo por segurança)")

    return ("OK", "", "")


def _sanear_plugins_www(www, diag_only=False, keep_apk=False):
    pdir = os.path.join(www, "js", "plugins")
    p_js = os.path.join(www, "js", "plugins.js")
    p_json = os.path.join(www, "data", "Plugins.json")

    alvo_arquivo = None
    is_js_wrapper = False
    if os.path.isfile(p_js):
        alvo_arquivo = p_js
        is_js_wrapper = True
    elif os.path.isfile(p_json):
        alvo_arquivo = p_json
    else:
        return

    raw = open(alvo_arquivo, "r", encoding="utf-8", newline="").read()
    ini_arr = raw.find("[")
    if ini_arr == -1:
        return

    dec = json.JSONDecoder()
    pos = ini_arr + 1
    n = len(raw)
    alvos_desativar = []
    avisos_diag = []

    while pos < n:
        while pos < n and raw[pos] in " \t\r\n,":
            pos += 1
        if pos >= n or raw[pos] == "]":
            break
        try:
            obj, end_pos = dec.raw_decode(raw, pos)
        except Exception:
            break
        if isinstance(obj, dict) and obj.get("status") is True:
            nome = str(obj.get("name", ""))
            acao, sig, motivo = _classificar_plugin(nome, pdir)
            if acao == "DESATIVAR":
                alvos_desativar.append((pos, end_pos, obj, sig, motivo))
            elif acao == "AVISAR":
                avisos_diag.append((nome, sig, motivo))
        pos = end_pos

    for nome, sig, motivo in avisos_diag:
        print("    [DIAG-PLUGIN] %s -> assinatura '%s' (%s)" % (nome, sig, motivo))

    if not alvos_desativar:
        print("    [OK] Nenhum plugin incompatível de APK/pré-carregamento ativo detetado.")
        return

    print("    [DIAG-PLUGIN] %d plugin(s) incompatível(is) detetado(s):" % len(alvos_desativar))
    for _, _, obj, sig, motivo in alvos_desativar:
        print("      - %s [assinatura: %s] -> %s" % (obj.get("name"), sig, motivo))

    if diag_only:
        print("    [--diag-plugins] Modo só de leitura ativo: nenhum ficheiro foi alterado.")
        return

    if keep_apk:
        print("    [--keep-apk-plugins] Plugins mantidos ativos conforme solicitado.")
        return

    bak_path = alvo_arquivo + ".bak"
    if not os.path.exists(bak_path):
        with open(bak_path, "w", encoding="utf-8", newline="") as fb:
            fb.write(raw)
        print("    [BACKUP] Cópia de segurança criada em: %s" % bak_path)

    novo_raw = raw
    alterados = 0
    for s, e, obj, sig, motivo in sorted(alvos_desativar, key=lambda x: x[0], reverse=True):
        bloco = novo_raw[s:e]
        m_st = re.search(r'("status"\s*:\s*)(true)\b', bloco)
        if not m_st:
            continue
        bloco_novo = bloco[:m_st.start(2)] + "false" + bloco[m_st.end(2):]
        try:
            obj_check = json.loads(bloco_novo)
            if (
                isinstance(obj_check, dict)
                and obj_check.get("status") is False
                and obj_check.get("name") == obj.get("name")
                and obj_check.get("parameters") == obj.get("parameters")
            ):
                novo_raw = novo_raw[:s] + bloco_novo + novo_raw[e:]
                alterados += 1
        except Exception:
            continue

    if alterados > 0:
        ini_check = novo_raw.find("[")
        dec.raw_decode(novo_raw, ini_check)
        with open(alvo_arquivo, "w", encoding="utf-8", newline="") as fw:
            fw.write(novo_raw)
        print("    [APLICADO] %d plugin(s) desativado(s) com segurança em %s." % (alterados, os.path.basename(alvo_arquivo)))


def cmd_plugins(www, diag_flag="0", keep_flag="0"):
    diag_only = (str(diag_flag) == "1")
    _sanear_plugins_www(www, diag_only=diag_only, keep_apk=(str(keep_flag) == "1"))
    lista, ok = carregar_plugins(www)
    if not ok:
        print("      AVISO: nao foi possivel ler a lista de plugins (plugins.js / Plugins.json).")
        return
    ativos = [x.get("name") for x in lista if x.get("status") and isinstance(x.get("name"), str)]
    print("      Plugins ativos detectados: %d (de %d listados)" % (len(ativos), len(lista)))
    res = [n for n in ativos if _hash_id(n.lower()) in _NOTA_TELA_HASH]
    cam = [n for n in ativos if any(k in n.lower() for k in ("cam", "zoom", "parallax", "foreground"))]
    if res:
        print("      Nota: Plugins de tela/resolucao: %s" % ", ".join(res))
    if cam:
        print("      Nota: Plugins de camera/zoom/camadas: %s" % ", ".join(cam))
    if diag_only:
        print("      [--diag-plugins] Modo somente leitura: auditoria de nomes de plugin ignorada.")
        return
    pdir = os.path.join(www, "js", "plugins")
    if not os.path.isdir(pdir):
        if ativos:
            print("      AVISO: js/plugins/ nao existe mas ha %d plugins ativos." % len(ativos))
        return
    existentes = set(os.listdir(pdir))
    por_baixo = {}
    for n in existentes:
        por_baixo.setdefault(n.lower(), n)
    faltando = []
    corrigidos = []
    for nome in ativos:
        alvo = nome + ".js"
        if alvo in existentes:
            continue
        real = por_baixo.get(alvo.lower())
        if real and "/" not in alvo:
            try:
                tmp = os.path.join(pdir, ".__ren_plugin")
                os.rename(os.path.join(pdir, real), tmp)
                os.rename(tmp, os.path.join(pdir, alvo))
                existentes.discard(real)
                existentes.add(alvo)
                corrigidos.append("%s -> %s" % (real, alvo))
            except OSError:
                faltando.append(nome)
        else:
            faltando.append(nome)
    if corrigidos:
        print("      Corrigida a caixa de %d arquivo(s) de plugin para casar com plugins.js: %s"
              % (len(corrigidos), "; ".join(corrigidos[:5])))
    if faltando:
        print("      AVISO: plugin(s) ativo(s) sem arquivo em js/plugins/: %s" % ", ".join(faltando[:5]))


# --------------------------------------------------------- 6. intro / diag
JS_INTRO = r"""
__MARKER_START__ */
(function () {
  'use strict';
  var TOTAL_FRAMES = __TOTAL_FRAMES__;
  var HAS_CREDITS = __HAS_CREDITS__;
  var FRAME_DELAY = 6;
  var CREDITS_DURATION = 300;
  var LOOKAHEAD = 2;
  var WATCHDOG = 900;
  var _introDone = false;

  function nomeFrame(i) { return 'abertura_' + (i < 10 ? '0' + i : String(i)); }

  /* Funciona em MV e MZ: intercepta o primeiro goto(Scene_Title) vindo do Boot. */
  var _SceneManager_goto = SceneManager.goto;
  SceneManager.goto = function (sceneClass) {
    if (!_introDone && sceneClass === Scene_Title && this._scene instanceof Scene_Boot &&
        !DataManager.isBattleTest() && !DataManager.isEventTest()) {
      _introDone = true;
      sceneClass = Scene_PortLansIntro;
    }
    _SceneManager_goto.call(this, sceneClass);
  };

  function Scene_PortLansIntro() {
    this.initialize.apply(this, arguments);
  }
  Scene_PortLansIntro.prototype = Object.create(Scene_Base.prototype);
  Scene_PortLansIntro.prototype.constructor = Scene_PortLansIntro;

  Scene_PortLansIntro.prototype.initialize = function () {
    Scene_Base.prototype.initialize.call(this);
    this._step = TOTAL_FRAMES > 0 ? 'frames' : 'credits';
    this._frameIndex = 1;
    this._shown = -1;
    this._tick = 0;
    this._wait = 0;
    this._creditsTimer = 0;
    this._sprite = null;
    this._bitmaps = [];
    this._creditsBmp = null;
    this._finished = false;
  };

  Scene_PortLansIntro.prototype.create = function () {
    Scene_Base.prototype.create.call(this);
    this._sprite = new Sprite();
    this._sprite.x = 0;
    this._sprite.y = 0;
    this.addChild(this._sprite);
    if (HAS_CREDITS) {
      this._creditsBmp = ImageManager.loadPicture('creditos');
    }
  };

  Scene_PortLansIntro.prototype.ensureFrame = function (i) {
    if (i >= 1 && i <= TOTAL_FRAMES && !this._bitmaps[i]) {
      this._bitmaps[i] = ImageManager.loadPicture(nomeFrame(i));
    }
    return this._bitmaps[i] || null;
  };

  Scene_PortLansIntro.prototype.releaseFrame = function (i) {
    var b = this._bitmaps[i];
    if (!b) return;
    this._bitmaps[i] = null;
    if (this._sprite && this._sprite.bitmap === b) return;
    if (typeof b.destroy === 'function') {
      try { b.destroy(); } catch (e) {}
    }
  };

  Scene_PortLansIntro.prototype.applyBitmap = function (bmp) {
    if (!bmp || !this._sprite) return;
    this._sprite.bitmap = bmp;
    var self = this;
    bmp.addLoadListener(function () {
      if (self._sprite && self._sprite.bitmap === bmp && bmp.width > 0 && bmp.height > 0) {
        self._sprite.scale.x = Graphics.width / bmp.width;
        self._sprite.scale.y = Graphics.height / bmp.height;
      }
    });
  };

  Scene_PortLansIntro.prototype.update = function () {
    Scene_Base.prototype.update.call(this);
    if (this._finished) return;
    if (Input.isTriggered('ok') || Input.isTriggered('cancel') || TouchInput.isTriggered()) {
      this.finishIntro();
      return;
    }
    if (this._step === 'frames') {
      for (var k = 0; k <= LOOKAHEAD; k++) this.ensureFrame(this._frameIndex + k);
      var cur = this._bitmaps[this._frameIndex];
      if (cur && !cur.isReady()) {
        this._wait++;
        if (this._wait > WATCHDOG) this.finishIntro();
        return;
      }
      this._wait = 0;
      if (this._shown !== this._frameIndex) {
        this.applyBitmap(cur);
        this._shown = this._frameIndex;
        this.releaseFrame(this._frameIndex - 1);
      }
      this._tick++;
      if (this._tick >= FRAME_DELAY) {
        this._tick = 0;
        this._frameIndex++;
        if (this._frameIndex > TOTAL_FRAMES) {
          this._step = 'credits';
          this._creditsTimer = 0;
          this._shown = -1;
        }
      }
    } else {
      if (!this._creditsBmp) { this.finishIntro(); return; }
      if (!this._creditsBmp.isReady()) {
        this._wait++;
        if (this._wait > WATCHDOG) this.finishIntro();
        return;
      }
      if (this._shown !== 'c') {
        this.applyBitmap(this._creditsBmp);
        this._shown = 'c';
        this.releaseFrame(TOTAL_FRAMES - 1);
        this.releaseFrame(TOTAL_FRAMES);
      }
      this._creditsTimer++;
      if (this._creditsTimer >= CREDITS_DURATION) this.finishIntro();
    }
  };

  Scene_PortLansIntro.prototype.finishIntro = function () {
    if (this._finished) return;
    this._finished = true;
    if (this._sprite) this._sprite.bitmap = null;
    for (var i = 1; i <= TOTAL_FRAMES; i++) this.releaseFrame(i);
    var cb = this._creditsBmp;
    this._creditsBmp = null;
    if (cb && typeof cb.destroy === 'function') {
      try { cb.destroy(); } catch (e) {}
    }
    this._bitmaps = [];
    if (typeof window !== 'undefined' && typeof window.gc === 'function') {
      try { window.gc(); } catch (e) {}
    }
    SceneManager.goto(Scene_Title);
  };
})();
__MARKER_END__
"""

MARKER_START = "/* === PORTLANS: ABERTURA ==="
MARKER_END = "/* === FIM PORTLANS ABERTURA === */"


def cmd_intro_assets(gif_path, cred_path, pic_dir):
    os.makedirs(pic_dir, exist_ok=True)
    if not HAS_PIL:
        print("      AVISO: Pillow ausente; abertura pulada.", file=sys.stderr)
        print("0 0")
        return
    for f in os.listdir(pic_dir):
        if re.match(r"^abertura_\d+\.png$", f) or f == "creditos.png":
            try:
                os.remove(os.path.join(pic_dir, f))
            except OSError:
                pass
    from PIL import ImageSequence
    frames = 0
    cred = 0
    if os.path.isfile(gif_path):
        with Image.open(gif_path) as im:
            for idx, fr in enumerate(ImageSequence.Iterator(im), 1):
                out = fr.convert("RGBA").resize((800, 600), resample_lanczos())
                out.save(os.path.join(pic_dir, "abertura_%02d.png" % idx), "PNG", optimize=True)
                frames = idx
    else:
        print("      AVISO: GIF da abertura nao encontrado: %s" % gif_path, file=sys.stderr)
    if os.path.isfile(cred_path):
        with Image.open(cred_path) as im:
            out = im.convert("RGBA").resize((800, 600), resample_lanczos())
            out.save(os.path.join(pic_dir, "creditos.png"), "PNG", optimize=True)
            cred = 1
    else:
        print("      AVISO: imagem de creditos nao encontrada: %s" % cred_path, file=sys.stderr)
    print("%d %d" % (frames, cred))


def cmd_intro_js(scene_file, frames, cred):
    txt, enc = ler_texto_enc(scene_file)
    bak = scene_file + ".bak"
    if not os.path.isfile(bak):
        shutil.copy2(scene_file, bak)
    codigo = (JS_INTRO.replace("__MARKER_START__", MARKER_START)
              .replace("__MARKER_END__", MARKER_END)
              .replace("__TOTAL_FRAMES__", str(int(frames)))
              .replace("__HAS_CREDITS__", "true" if int(cred) else "false"))
    padrao = re.compile(re.escape(MARKER_START) + r".*?" + re.escape(MARKER_END), re.S)
    if padrao.search(txt):
        txt = padrao.sub(lambda m: codigo.strip(), txt)
    else:
        txt = txt.rstrip() + "\n" + codigo
    with open(scene_file, "w", encoding=enc, newline="") as f:
        f.write(txt)
    print("      Scene_PortLansIntro injetada com sucesso (%s quadros%s)." % (frames, " + 5s creditos" if int(cred) else ""))


JS_DIAG = r"""/*:
 * @plugindesc Logger leve de diagnostico para pmjs (H700). Remova apos testar.
 * @author PortLans
 */
(function () {
  'use strict';
  var _smUpdate = Scene_Map.prototype.update;
  Scene_Map.prototype.update = function () {
    _smUpdate.call(this);
    if ($gameMap && Graphics.frameCount % 60 === 0) {
      try {
        console.log('[NM_PortFix] frame=' + Graphics.frameCount +
          ' dx=' + $gameMap.displayX().toFixed(2) +
          ' dy=' + $gameMap.displayY().toFixed(2) +
          ' skip=' + Graphics._skipCount);
      } catch (e) {}
    }
  };
})();
"""

JS_MEMORY_UI = r'''
//=============================================================================
// NM_PortMemoryUI.js (v1.0) - profiler visual/memoria para PMJS
// Diagnostico de baixo impacto; nao altera frames de CGI nem a logica do jogo.
//=============================================================================
/*:
 * @plugindesc v1.0 Diagnostico de sprites, CGIs, animacoes, janelas, imagens e memoria.
 * @author PortLans
 * @param enabled
 * @default true
 * @param logEverySec
 * @default 15
 * @param maxErrors
 * @default 3
 * @help Registra relatorios [NM_PortMemoryUI] no console/log do processo PMJS.
 * Mede tempo de update por categoria e contagens visuais; memoria so quando a
 * runtime expoe process.memoryUsage ou performance.memory. Nao limpa caches nem
 * pula frames: isso evita quebrar CGIs, animacoes, transicoes e plugins de jogo.
 */
(function () {
  'use strict';
  var NAME = 'NM_PortMemoryUI';
  var PREFIX = '[NM_PortMemoryUI] ';
  var root = (typeof window !== 'undefined') ? window : (typeof global !== 'undefined' ? global : null);
  if (root && root.__NM_PortMemoryUILoaded) return;
  if (root) root.__NM_PortMemoryUILoaded = true;
  var P = {};
  try { P = PluginManager.parameters(NAME) || {}; } catch (e) {}
  function bool(v, d) { if (v == null || v === '') return d; return /^(true|1|on)$/i.test(String(v)); }
  function integer(v, d, lo, hi) { var n = parseInt(v, 10); return isFinite(n) ? Math.max(lo, Math.min(hi, n)) : d; }
  var enabled = bool(P.enabled, true);
  var interval = integer(P.logEverySec, 15, 5, 300) * 1000;
  var maxErrors = integer(P.maxErrors, 3, 1, 10);
  var errors = 0, lastReport = Date.now(), lastFrame = 0, frames = 0, slowFrames = 0, frameTotal = 0, frameMax = 0;
  var buckets = {};
  var counts = { animation: 0, picture: 0, character: 0, battler: 0, window: 0, bitmapLoad: 0, imageLoad: 0 };
  var sceneChanges = 0, lastScene = '';
  function log(s) { try { if (typeof console !== 'undefined' && console && console.log) console.log(PREFIX + s); } catch (e) {} }
  function now() { try { if (performance && performance.now) return performance.now(); } catch (e) {} return Date.now(); }
  function record(key, ms) { var b = buckets[key] || (buckets[key] = { n: 0, total: 0, max: 0 }); b.n++; b.total += ms; if (ms > b.max) b.max = ms; }
  function wrap(Ctor, method, key) {
    try { if (!Ctor || !Ctor.prototype || typeof Ctor.prototype[method] !== 'function') return;
      var original = Ctor.prototype[method]; if (original.__nmMemoryUI) return;
      var wrapped = function () { var t = now(), out; try { out = original.apply(this, arguments); return out; }
        finally { var dt = now() - t; record(key, dt); if (key.indexOf('CGI/') === 0) counts.animation++; else if (key.indexOf('Sprite_Picture') === 0) counts.picture++; else if (key.indexOf('Sprite_Character') === 0) counts.character++; else if (key.indexOf('Sprite_Battler') === 0) counts.battler++; else if (key.indexOf('Window_Base') === 0) counts.window++; } };
      wrapped.__nmMemoryUI = true; Ctor.prototype[method] = wrapped;
    } catch (e) { errors++; log('AVISO patch ' + key + '.' + method + ': ' + e); }
  }
  function countTree(node, out, depth) {
    if (!node || depth > 30) return;
    try { var n = node.constructor && node.constructor.name || 'DisplayObject'; out[n] = (out[n] || 0) + 1;
      var ch = node.children; if (ch && ch.length) for (var i = 0; i < ch.length; i++) countTree(ch[i], out, depth + 1);
    } catch (e) {}
  }
  function memoryInfo() {
    var a = [];
    try { if (typeof process !== 'undefined' && process && typeof process.memoryUsage === 'function') {
      var m = process.memoryUsage(); if (m.rss != null) a.push('rss=' + Math.round(m.rss / 1048576) + 'MB');
      if (m.heapUsed != null) a.push('heap=' + Math.round(m.heapUsed / 1048576) + '/' + Math.round((m.heapTotal || 0) / 1048576) + 'MB');
      if (m.external != null) a.push('external=' + Math.round(m.external / 1048576) + 'MB');
    } } catch (e) {}
    try { if (typeof performance !== 'undefined' && performance && performance.memory && performance.memory.usedJSHeapSize != null) {
      var pm = performance.memory; a.push('jsHeap=' + Math.round(pm.usedJSHeapSize / 1048576) + '/' + Math.round(pm.jsHeapSizeLimit / 1048576) + 'MB');
    } } catch (e) {}
    return a.length ? a.join(' ') : 'memoria=indisponivel-na-runtime';
  }
  function textureInfo() {
    try { var p = (typeof PIXI !== 'undefined') ? PIXI : null; if (p && p.utils && p.utils.TextureCache) return 'textureCache=' + Object.keys(p.utils.TextureCache).length; } catch (e) {}
    return 'textureCache=n/d';
  }
  function report() {
    var sec = Math.max(0.001, (Date.now() - lastReport) / 1000);
    var fps = frames / sec; var avg = frames ? frameTotal / frames : 0;
    var scene = ''; try { scene = SceneManager._scene && SceneManager._scene.constructor ? SceneManager._scene.constructor.name : 'nenhuma'; } catch (e) { scene = '?'; }
    if (scene !== lastScene) { sceneChanges++; lastScene = scene; }
    var tree = {}; try { if (SceneManager._scene) countTree(SceneManager._scene, tree, 0); } catch (e) {}
    var top = Object.keys(tree).sort(function(a,b){return tree[b]-tree[a];}).slice(0,8).map(function(k){return k+':'+tree[k];}).join(',');
    var costs = Object.keys(buckets).map(function(k){var b=buckets[k]; return k+' n='+b.n+' avg='+ (b.n ? (b.total/b.n).toFixed(2) : '0')+'ms max='+b.max.toFixed(2)+'ms';}).join(' | ');
    log('RELATORIO cena=' + scene + ' fps=' + fps.toFixed(1) + ' frameMedio=' + avg.toFixed(2) + 'ms frameMax=' + frameMax.toFixed(2) + 'ms lentos=' + slowFrames + ' trocasCena=' + sceneChanges);
    log('OBJETOS ' + (top || 'n/d') + ' | ' + textureInfo());
    log('CHAMADAS ' + JSON.stringify(counts) + (costs ? ' | TEMPOS ' + costs : ''));
    log('MEMORIA ' + memoryInfo());
    buckets = {}; counts = { animation: 0, picture: 0, character: 0, battler: 0, window: 0, bitmapLoad: 0, imageLoad: 0 };
    frames = 0; slowFrames = 0; frameTotal = 0; frameMax = 0; lastReport = Date.now(); sceneChanges = 0;
  }
  if (!enabled) { log('desativado por parametro.'); return; }
  // RPG Maker MV/MZ: instrumentacao de tempo sem alterar retorno/argumentos.
  wrap(typeof Sprite_Animation !== 'undefined' ? Sprite_Animation : null, 'update', 'CGI/Sprite_Animation');
  wrap(typeof Sprite_AnimationMV !== 'undefined' ? Sprite_AnimationMV : null, 'update', 'CGI/Sprite_AnimationMV');
  wrap(typeof Sprite_Picture !== 'undefined' ? Sprite_Picture : null, 'update', 'CGI/Sprite_Picture');
  wrap(typeof Sprite_Character !== 'undefined' ? Sprite_Character : null, 'update', 'Sprite_Character');
  wrap(typeof Sprite_Battler !== 'undefined' ? Sprite_Battler : null, 'update', 'Sprite_Battler');
  wrap(typeof Window_Base !== 'undefined' ? Window_Base : null, 'update', 'Window_Base');
  wrap(typeof Window_Base !== 'undefined' ? Window_Base : null, 'refresh', 'Window_Base.refresh');
  try { if (typeof ImageManager !== 'undefined') {
    ['loadBitmap','loadPicture','loadAnimation'].forEach(function(k){ var o=ImageManager[k]; if(typeof o!=='function'||o.__nmMemoryUI)return; var w=function(){counts.imageLoad++; return o.apply(this,arguments);}; w.__nmMemoryUI=true; ImageManager[k]=w; });
  } } catch (e) { log('AVISO instrumentacao ImageManager: ' + e); }
  try { if (typeof SceneManager !== 'undefined' && typeof SceneManager.updateMain === 'function') {
    var originalMain = SceneManager.updateMain;
    if (!originalMain.__nmMemoryUI) { var wrappedMain = function(){ var t=now(); try { return originalMain.apply(this,arguments); } finally { var dt=now()-t; frames++; frameTotal+=dt; if(dt>frameMax)frameMax=dt; if(dt>33.3)slowFrames++; if(Date.now()-lastReport>=interval)report(); } }; wrappedMain.__nmMemoryUI=true; SceneManager.updateMain=wrappedMain; }
  } } catch (e) { log('AVISO SceneManager: ' + e); }
  log('ativo v1.0; relatorio a cada ' + (interval/1000) + 's; engine=' + (typeof Utils !== 'undefined' ? Utils.RPGMAKER_NAME + ' ' + Utils.RPGMAKER_VERSION : 'n/d'));
  log('modo conservador: mede CGIs/animações/janelas/imagens; nao pula frames nem limpa cache automaticamente.');
})();
'''


JS_SCENEMEMORY = r'''
//=============================================================================
// NM_PortSceneMemory.js v1.1
// Modo seguro: diagnostico de cenas, menus e carregamento de imagens.
// Nao limpa caches, nao destroi texturas e nao altera animacoes/movimento.
// Compativel por deteccao com RPG Maker MV/MZ (PIXI/SceneManager opcionais).
//=============================================================================
/*:
 * @plugindesc v1.1 Diagnostico seguro de memoria/cenas para ports PMJS.
 * @author PortLans
 *
 * @param enabled
 * @text Ativar plugin
 * @type boolean
 * @default true
 *
 * @param logIntervalSec
 * @text Intervalo do relatorio (segundos)
 * @type number
 * @min 5
 * @default 15
 *
 * @param logSceneTransitions
 * @text Registrar troca de cenas
 * @type boolean
 * @default true
 *
 * @param logImageLoads
 * @text Contar pedidos de imagens
 * @type boolean
 * @default true
 *
 * @param verbose
 * @text Log detalhado
 * @type boolean
 * @default false
 *
 * @help
 * MODO SEGURO: este plugin apenas observa e registra. Nao descarrega recursos.
 * Nao intercepta menus para impedir preloads, pois isso depende do plugin de CG
 * especifico do jogo e poderia causar imagens ausentes/tela preta.
 *
 * Funcoes futuras de carregamento sob demanda exigem integracao com o menu de
 * cenas do jogo. Este modulo nao presume nomes/formatos de arquivos de CG.
 *
 * Prefixo dos logs: [NM_PortSceneMemory]
 */
(function() {
  'use strict';

  var PLUGIN = 'NM_PortSceneMemory';
  var PREFIX = '[NM_PortSceneMemory] ';
  var root = (typeof window !== 'undefined') ? window :
             ((typeof globalThis !== 'undefined') ? globalThis : this);
  if (root.__NM_PortSceneMemory_v11) return;
  root.__NM_PortSceneMemory_v11 = true;

  var params = {};
  try {
    if (root.PluginManager && root.PluginManager.parameters) {
      params = root.PluginManager.parameters(PLUGIN) || {};
    }
  } catch (_) {}

  function bool(value, fallback) {
    if (value === undefined || value === null || value === '') return fallback;
    return /^(true|1|on)$/i.test(String(value));
  }
  function number(value, fallback, min) {
    var n = Number(value);
    return isFinite(n) ? Math.max(min, n) : fallback;
  }
  function log(message) {
    try { if (root.console && root.console.log) root.console.log(PREFIX + message); } catch (_) {}
  }
  function sceneName() {
    try {
      var scene = root.SceneManager && root.SceneManager._scene;
      return scene && scene.constructor ? scene.constructor.name : 'none';
    } catch (_) { return 'unknown'; }
  }
  function textureCount() {
    try {
      var pixi = root.PIXI;
      if (pixi && pixi.utils && pixi.utils.TextureCache) {
        return Object.keys(pixi.utils.TextureCache).length;
      }
    } catch (_) {}
    return -1;
  }
  function memoryInfo() {
    try {
      if (root.performance && root.performance.memory) {
        var m = root.performance.memory;
        return 'heap=' + Math.round(m.usedJSHeapSize / 1048576) + '/' +
          Math.round(m.jsHeapSizeLimit / 1048576) + 'MB';
      }
    } catch (_) {}
    return 'heap=N/D';
  }

  var enabled = bool(params.enabled, true);
  if (!enabled) return;
  var interval = number(params.logIntervalSec, 15, 5) * 1000;
  var logTransitions = bool(params.logSceneTransitions, true);
  var logImageLoads = bool(params.logImageLoads, true);
  var verbose = bool(params.verbose, false);
  var stats = {
    frames: 0, frameMsTotal: 0, frameMsMax: 0,
    imageRequests: 0, imageByMethod: {}, sceneChanges: 0,
    startedAt: Date.now(), lastReport: Date.now(), lastScene: ''
  };

  try {
    var sm = root.SceneManager;
    if (sm && typeof sm.updateMain === 'function' && !sm.updateMain.__nmPSM11) {
      var originalUpdateMain = sm.updateMain;
      var wrappedUpdateMain = function() {
        var start = (root.performance && root.performance.now) ? root.performance.now() : Date.now();
        try { return originalUpdateMain.apply(this, arguments); }
        finally {
          var end = (root.performance && root.performance.now) ? root.performance.now() : Date.now();
          var elapsed = Math.max(0, end - start);
          stats.frames++;
          stats.frameMsTotal += elapsed;
          if (elapsed > stats.frameMsMax) stats.frameMsMax = elapsed;
          var current = sceneName();
          if (current !== stats.lastScene) {
            if (stats.lastScene) {
              stats.sceneChanges++;
              if (logTransitions) log('SCENE ' + stats.lastScene + ' -> ' + current +
                ' | textureCache=' + (textureCount() < 0 ? 'N/D' : textureCount()));
            }
            stats.lastScene = current;
          }
          var now = Date.now();
          if (now - stats.lastReport >= interval) report();
        }
      };
      wrappedUpdateMain.__nmPSM11 = true;
      sm.updateMain = wrappedUpdateMain;
    }
  } catch (e) { log('WARN hook SceneManager: ' + String(e)); }

  function wrapImageMethod(owner, methodName) {
    try {
      if (!owner || typeof owner[methodName] !== 'function' || owner[methodName].__nmPSM11) return;
      var original = owner[methodName];
      var wrapped = function() {
        stats.imageRequests++;
        stats.imageByMethod[methodName] = (stats.imageByMethod[methodName] || 0) + 1;
        if (verbose) {
          var label = '';
          try { label = Array.prototype.slice.call(arguments, 0, 2).join('/'); } catch (_) {}
          log('IMAGE_REQUEST ' + methodName + ' ' + label);
        }
        return original.apply(this, arguments);
      };
      wrapped.__nmPSM11 = true;
      owner[methodName] = wrapped;
    } catch (e) { log('WARN hook ' + methodName + ': ' + String(e)); }
  }
  if (logImageLoads && root.ImageManager) {
    ['loadBitmap', 'loadPicture', 'loadAnimation', 'loadCharacter', 'loadFace', 'loadSystem']
      .forEach(function(name) { wrapImageMethod(root.ImageManager, name); });
  }

  function report() {
    var now = Date.now();
    var elapsed = Math.max(1, now - stats.lastReport);
    var avg = stats.frames ? (stats.frameMsTotal / stats.frames).toFixed(2) : 'N/D';
    var max = stats.frames ? stats.frameMsMax.toFixed(2) : 'N/D';
    var fps = stats.frames ? (stats.frames * 1000 / elapsed).toFixed(1) : 'N/D';
    var tex = textureCount();
    log('REPORT scene=' + sceneName() + ' fpsAprox=' + fps +
      ' frameAvg=' + avg + 'ms frameMax=' + max + 'ms' +
      ' imageRequests=' + stats.imageRequests +
      ' textureCache=' + (tex < 0 ? 'N/D' : tex) +
      ' sceneChanges=' + stats.sceneChanges + ' ' + memoryInfo());
    if (verbose) log('IMAGE_METHODS ' + JSON.stringify(stats.imageByMethod));
    stats.frames = 0;
    stats.frameMsTotal = 0;
    stats.frameMsMax = 0;
    stats.imageRequests = 0;
    stats.imageByMethod = {};
    stats.lastReport = now;
  }

  root.NM_PortSceneMemory = {
    report: report,
    status: function() {
      return {
        scene: sceneName(), textureCache: textureCount(),
        sceneChanges: stats.sceneChanges, imageRequests: stats.imageRequests,
        automaticCleanup: false, onDemandCGLoading: false
      };
    }
  };

  log('ATIVO v1.1 | modo=SAFE_DIAGNOSTIC | cleanup=OFF | alteracaoMenus=OFF' +
      ' | logInterval=' + Math.round(interval / 1000) + 's');
  log('INFO: carregamento sob demanda de CG ainda requer adaptador especifico do jogo.');
})();
'''

JS_OPTIMIZER = r'''
//=============================================================================
// NM_PortOptimizer.js  (v1.2)
//=============================================================================

/*:
 * @plugindesc v1.2 Otimizador seguro para portateis fracos. Nivel 0: medicao e log. Nivel 2A: pula a atualizacao visual de sprites de eventos fora da tela.
 * @author PortLans
 *
 * @param skipOffscreen
 * @desc true = pula a atualizacao VISUAL de sprites de eventos longe da camera (nivel 2A). Padrao: true.
 * @default true
 *
 * @param minSprites
 * @desc So ativa o pulo em mapas com pelo menos esta quantidade de sprites de personagem.
 * @default 15
 *
 * @param marginTiles
 * @desc Margem (em tiles) alem da borda da tela antes de pular um sprite.
 * @default 4
 *
 * @param heartbeatFrames
 * @desc A cada N frames um sprite pulado recebe uma atualizacao completa (0 = nunca).
 * @default 120
 *
 * @param warmupFrames
 * @desc Frames de espera apos entrar num mapa antes de comecar a pular.
 * @default 10
 *
 * @param logEverySec
 * @desc Intervalo (segundos) do relatorio de desempenho no log.
 * @default 15
 *
 * @param maxErrors
 * @desc Erros do proprio plugin tolerados antes de desligar o modulo.
 * @default 3
 *
 * @param profiler
 * @desc true = mede tempo de logica e de sprites por mapa e escreve no log (nivel 0).
 * @default true
 *
 * @help
 * NM_PortOptimizer - plugin do PortLans (nao faz parte do jogo original).
 *
 * Seguranca:
 *  - nao altera arquivos, imagens, saves, variaveis, switches nem eventos;
 *  - tudo roda dentro de try/catch; erros do plugin vao para o log com o
 *    prefixo [NM_PortOptimizer] e, ao atingir maxErrors, o modulo se desliga
 *    sozinho e o jogo segue em modo normal;
 *  - para remover: apague a linha NM_PortOptimizer do js/plugins.js.
 *
 * Nivel 0 (profiler): a cada logEverySec segundos escreve no log o fps (sem
 * contar trocas de mapa e menus), o tempo medio/maximo da logica do mapa e dos
 * sprites, quadros lentos, tempo parado (parado=) e memoria (rss/livre).
 * Quando o mapa fica 1 s ou mais sem atualizar, escreve uma linha PARADA com a
 * memoria livre e o evento/comando em execucao. Alerta se a memoria livre cair
 * abaixo de 100 MB.
 *
 * Veredito (v1.2): a cada janela escreve uma linha VEREDITO que separa o tempo
 * do quadro em logica, sprites, outros da cena (janelas/plugins) e externo
 * (render/GPU/IO/pmjs) e classifica: LISO, PICOS, JS, EXTERNO, MEMORIA ou
 * PARADA. A cada minuto escreve uma linha CONCLUSAO dizendo se ha margem para
 * otimizar por plugin ou se o limite esta fora do JS. E uma heuristica.
 *
 * Nivel 2A (skipOffscreen): nao atualiza sprites de EVENTOS que estao longe da
 * camera. So afeta o visual. Nunca pula jogador, seguidores ou veiculos, nem
 * sprites com animacao ou balao em andamento. Desliga sozinho se houver zoom,
 * rotacao, escala ou coordenadas fora do padrao do MV.
 * Coloque <noskip> na nota de um evento para nunca pular o sprite dele.
 */

(function () {
  'use strict';

  var NAME = 'NM_PortOptimizer';
  var VERSION = '1.2';
  var PREFIX = '[NM_PortOptimizer] ';

  // Evita carregar duas vezes (plugin listado em duplicidade).
  var G = (typeof window !== 'undefined') ? window : ((typeof global !== 'undefined') ? global : null);
  if (G) {
    if (G.__NM_PortOptimizerLoaded) { return; }
    G.__NM_PortOptimizerLoaded = true;
  }

  // ---------------------------------------------------------------- utilidades
  var errLogs = 0;
  var idSeq = 0;

  function log(msg) {
    try {
      if (typeof console !== 'undefined' && console && typeof console.log === 'function') {
        console.log(PREFIX + msg);
      }
    } catch (e) { /* log nunca pode derrubar o jogo */ }
  }

  function num(v) {
    return (typeof v === 'number' && isFinite(v)) ? v : 0;
  }

  var now = (function () {
    try {
      if (typeof performance !== 'undefined' && performance && typeof performance.now === 'function') {
        return function () { return performance.now(); };
      }
    } catch (e) { }
    return function () { return Date.now(); };
  })();

  function toBool(v, def) {
    if (v === undefined || v === null || v === '') { return def; }
    var s = String(v).toLowerCase();
    if (s === 'true' || s === '1' || s === 'on') { return true; }
    if (s === 'false' || s === '0' || s === 'off') { return false; }
    return def;
  }

  function toInt(v, def, min, max) {
    var n = parseInt(v, 10);
    if (isNaN(n)) { return def; }
    if (n < min) { n = min; }
    if (n > max) { n = max; }
    return n;
  }

  function mapName(id) {
    try {
      if (typeof $dataMapInfos !== 'undefined' && $dataMapInfos && $dataMapInfos[id] && $dataMapInfos[id].name) {
        return String($dataMapInfos[id].name);
      }
    } catch (e) { }
    return '';
  }

  function ctxInfo() {
    try {
      var id = (typeof $gameMap !== 'undefined' && $gameMap && typeof $gameMap.mapId === 'function') ? $gameMap.mapId() : -1;
      var fr = (typeof Graphics !== 'undefined' && Graphics && typeof Graphics.frameCount === 'number') ? Graphics.frameCount : -1;
      return 'mapa=' + id + ' "' + mapName(id) + '" frame=' + fr;
    } catch (e) {
      return 'mapa=?';
    }
  }

  function nameOf(o) {
    try { return (o && o.constructor && o.constructor.name) ? o.constructor.name : '?'; } catch (e) { return '?'; }
  }

  function engineName() {
    try {
      if (typeof Utils !== 'undefined' && Utils && Utils.RPGMAKER_NAME) {
        return String(Utils.RPGMAKER_NAME) + ' ' + String(Utils.RPGMAKER_VERSION || '');
      }
    } catch (e) { }
    return 'versao desconhecida';
  }

  // ------------------------------------------------------------- configuracao
  var P = {};
  try {
    if (typeof PluginManager !== 'undefined' && PluginManager && typeof PluginManager.parameters === 'function') {
      P = PluginManager.parameters(NAME) || {};
    }
  } catch (e) { P = {}; }

  var CFG = {
    skip: toBool(P.skipOffscreen, true),
    minSprites: toInt(P.minSprites, 25, 1, 5000),
    marginTiles: toInt(P.marginTiles, 4, 2, 20),
    heartbeat: toInt(P.heartbeatFrames, 120, 0, 3600),
    warmup: toInt(P.warmupFrames, 10, 0, 600),
    logSec: toInt(P.logEverySec, 15, 5, 3600),
    maxErrors: toInt(P.maxErrors, 3, 1, 20),
    profiler: toBool(P.profiler, true)
  };

  // Modulos: cada um pode ser desligado sem afetar o jogo.
  var MOD = {
    core: { name: 'core', errors: 0, disabled: false },
    profiler: { name: 'profiler', errors: 0, disabled: !CFG.profiler },
    skip: { name: 'skipOffscreen', errors: 0, disabled: !CFG.skip }
  };

  function disable(mod, motivo) {
    if (mod === MOD.core) {
      MOD.core.disabled = true;
      MOD.profiler.disabled = true;
      MOD.skip.disabled = true;
    } else {
      mod.disabled = true;
    }
    log('MODULO DESLIGADO: ' + mod.name + ' (' + motivo + '). O jogo segue em modo normal.');
  }

  function fail(mod, onde, e, forcar) {
    mod.errors++;
    var msg = (e && e.message) ? e.message : String(e);
    if (errLogs < 40) {
      errLogs++;
      log('ERRO modulo=' + mod.name + ' onde=' + onde + ' ' + ctxInfo() + ' msg=' + msg);
    }
    if (!mod.disabled && (forcar || mod.errors >= CFG.maxErrors)) {
      disable(mod, forcar ? 'erro critico' : (mod.errors + ' erros'));
    }
  }

  function patch(Ctor, method, factory) {
    try {
      if (!Ctor || !Ctor.prototype || typeof Ctor.prototype[method] !== 'function') {
        log('AVISO: ' + method + ' indisponivel; ajuste pulado.');
        return false;
      }
      Ctor.prototype[method] = factory(Ctor.prototype[method]);
      return true;
    } catch (e) {
      log('ERRO ao instalar gancho ' + method + ': ' + (e && e.message ? e.message : e));
      return false;
    }
  }

  // ------------------------------------------------------------------- estado
  var ST = {
    frame: 0, mapId: -1, mapFrames: 0, sprites: 0, why: '',
    winStart: null, winFrames: 0,
    logicSum: 0, logicMax: 0, visSum: 0, visMax: 0, slow: 0,
    frameLogic: 0, skippedNow: 0, skipSum: 0, calibBad: 0,
    inScene: true, lastEnd: null, activeMs: 0, activeFrames: 0,
    gapSum: 0, gapCount: 0, gapMax: 0, outFrames: 0, outMs: 0,
    memFreeMin: null, lastMemT: 0, lastMemWarn: -100000, memWarns: 0,
    lastStall: -100000, stallLogs: 0,
    sceneSum: 0, sceneMax: 0, sceneFrames: 0
  };
  var AG = { total: 0, startT: null, lastConcl: -100000, sec: { LISO: 0, PICOS: 0, JS: 0, EXTERNO: 0, MEMORIA: 0, PARADA: 0 } };
  var ctx = { on: false, W: 0, H: 0, mX: 0, mY: 0 };

  function resetWindow(t) {
    ST.winStart = t;
    ST.winFrames = 0;
    ST.logicSum = 0; ST.logicMax = 0;
    ST.visSum = 0; ST.visMax = 0;
    ST.slow = 0; ST.skipSum = 0;
    ST.activeMs = 0; ST.activeFrames = 0;
    ST.gapSum = 0; ST.gapCount = 0; ST.gapMax = 0;
    ST.outFrames = 0; ST.outMs = 0;
    ST.memFreeMin = null;
    ST.sceneSum = 0; ST.sceneMax = 0; ST.sceneFrames = 0;
  }

  // ------------------------------------------------------------------ memoria
  var fsRef = null;
  var fsTried = false;

  function readFreeMb() {
    try {
      if (!fsTried) {
        fsTried = true;
        if (typeof require === 'function') { fsRef = require('fs'); }
      }
      if (!fsRef || typeof fsRef.readFileSync !== 'function') { return -1; }
      var txt = String(fsRef.readFileSync('/proc/meminfo', 'utf8'));
      var i = txt.indexOf('MemAvailable:');
      if (i < 0) { return -1; }
      var kb = parseInt(txt.substr(i + 13).trim(), 10);
      return isNaN(kb) ? -1 : Math.round(kb / 1024);
    } catch (e) {
      return -1;
    }
  }

  function rssMb() {
    try {
      if (typeof process !== 'undefined' && process && typeof process.memoryUsage === 'function') {
        var r = (typeof process.memoryUsage.rss === 'function') ? process.memoryUsage.rss() : process.memoryUsage().rss;
        return Math.round(r / 1048576);
      }
    } catch (e) { }
    return -1;
  }

  function memText() {
    var f = readFreeMb();
    var r = rssMb();
    return 'mem=rss:' + (r < 0 ? 'n/d' : (r + 'MB')) + ' livre:' + (f < 0 ? 'n/d' : (f + 'MB'));
  }

  function sampleMem(t) {
    if (t - ST.lastMemT < 5000) { return; }
    ST.lastMemT = t;
    var f = readFreeMb();
    if (f < 0) { return; }
    if (ST.memFreeMin === null || f < ST.memFreeMin) { ST.memFreeMin = f; }
    if (f < 100 && t - ST.lastMemWarn > 10000 && ST.memWarns < 20) {
      ST.lastMemWarn = t;
      ST.memWarns++;
      var r = rssMb();
      log('ALERTA memoria baixa: livre=' + f + 'MB rss=' + (r < 0 ? 'n/d' : (r + 'MB')) + ' ' + ctxInfo());
    }
  }

  function interpInfo() {
    try {
      var it = (typeof $gameMap !== 'undefined' && $gameMap) ? $gameMap._interpreter : null;
      if (it && typeof it.isRunning === 'function' && it.isRunning()) {
        var cmd = (it._list && it._list[it._index]) ? it._list[it._index].code : '?';
        return 'evento=' + it._eventId + ' cmd=' + cmd;
      }
    } catch (e) { }
    return 'evento=nenhum';
  }

  function logStall(gap, t) {
    if (ST.stallLogs >= 30 || t - ST.lastStall < 2000) { return; }
    ST.stallLogs++;
    ST.lastStall = t;
    log('PARADA de ' + Math.round(gap) + ' ms sem atualizar o mapa' + (ST.mapFrames <= 2 ? ' [troca de mapa]' : '') +
      ' | ' + memText() + ' | ' + interpInfo() + ' | ' + ctxInfo());
  }

  function skipState() {
    if (!CFG.skip) { return 'desligado'; }
    if (MOD.skip.disabled) { return 'DESLIGADO_POR_ERRO'; }
    if (ST.why) { return 'inativo(' + ST.why + ')'; }
    return 'ATIVO';
  }

  // ----------------------------------------------------------------- veredito
  var BUDGET_MS = 16.67;

  function classify(t) {
    var n = ST.winFrames;
    var wall = (ST.winStart === null) ? 0 : ((t - ST.winStart) / 1000);
    var d = n > 0 ? n : 1;
    var interval = ST.activeFrames > 0 ? (ST.activeMs / ST.activeFrames) : 0;
    var fps = ST.activeMs > 0 ? (ST.activeFrames * 1000 / ST.activeMs) : 0;
    var logicAvg = ST.logicSum / d;
    var visAvg = ST.visSum / d;
    var sceneAvg = ST.sceneFrames > 0 ? (ST.sceneSum / ST.sceneFrames) : (logicAvg + visAvg);
    var outros = Math.max(0, sceneAvg - logicAvg - visAvg);
    var externo = Math.max(0, interval - sceneAvg);
    var slowFrac = n > 0 ? (ST.slow / n) : 0;
    var folga = Math.max(0, Math.round((1 - sceneAvg / BUDGET_MS) * 100));
    var r = { cat: 'CURTA', msg: '', wall: wall, fps: fps, interval: interval, logic: logicAvg, vis: visAvg,
      outros: outros, cena: sceneAvg, externo: externo, folga: folga, slowFrac: slowFrac };
    if (n < 30 && ST.gapCount === 0) { r.msg = 'amostra curta'; return r; }
    if (ST.memFreeMin !== null && ST.memFreeMin < 120) {
      r.cat = 'MEMORIA';
      r.msg = 'RAM quase no fim (livre_min=' + ST.memFreeMin + 'MB): o limite e a memoria; plugin nao resolve';
    } else if (ST.gapMax >= 3000) {
      r.cat = 'PARADA';
      r.msg = 'parada de ' + (ST.gapMax / 1000).toFixed(1) + 's sem atualizar (carregamento/IO/memoria): limite fora do JS';
    } else if (fps >= 57 && slowFrac < 0.03 && ST.logicMax < 100) {
      r.cat = 'LISO';
      r.msg = 'ja esta em ~60 fps: sem margem para ganhar';
    } else if (fps >= 57) {
      r.cat = 'PICOS';
      r.msg = 'fps medio ok, mas ' + (slowFrac * 100).toFixed(1) + '% dos quadros >25ms e pico de logica de ' +
        ST.logicMax.toFixed(0) + 'ms: ha margem em eventos/salvamento, nao em sprites';
    } else if (sceneAvg >= 0.6 * interval) {
      r.cat = 'JS';
      var maior = 'logica';
      var mv = logicAvg;
      if (visAvg > mv) { maior = 'sprites'; mv = visAvg; }
      if (outros > mv) { maior = 'outros da cena (janelas/plugins)'; mv = outros; }
      r.msg = 'o JS ocupa ' + sceneAvg.toFixed(1) + ' de ' + interval.toFixed(1) + 'ms por quadro (maior fatia: ' + maior +
        '): ha margem para otimizar por plugin';
    } else {
      r.cat = 'EXTERNO';
      r.msg = 'so ' + sceneAvg.toFixed(1) + ' de ' + interval.toFixed(1) + 'ms por quadro e JS; o resto (' + externo.toFixed(1) +
        'ms) e render/GPU/IO/pmjs: sem margem por plugin';
    }
    return r;
  }

  function conclude(t) {
    if (AG.total < 30 || t - AG.lastConcl < 60000) { return; }
    AG.lastConcl = t;
    var S = AG.sec;
    function pct(k) { return Math.round(S[k] * 100 / AG.total); }
    var js = (S.JS + S.PICOS) / AG.total;
    var ext = (S.EXTERNO + S.MEMORIA + S.PARADA) / AG.total;
    var txt;
    if (js >= 0.25 && ext >= 0.25) {
      txt = 'MISTO: JS/logica em ' + Math.round(js * 100) + '% do tempo e fora do JS em ' + Math.round(ext * 100) + '%';
    } else if (js >= 0.25) {
      txt = 'HA MARGEM no JS/logica (' + Math.round(js * 100) + '% do tempo): vale otimizar eventos/sprites';
    } else if (ext >= 0.25) {
      txt = 'SEM MARGEM POR PLUGIN: o limite esta fora do JS (render/RAM/carga) em ' + Math.round(ext * 100) + '% do tempo';
    } else {
      txt = 'JOGO JA LISO (' + pct('LISO') + '% do tempo em ~60 fps): sem o que melhorar';
    }
    log('CONCLUSAO (' + (AG.total / 60).toFixed(1) + ' min medidos): LISO ' + pct('LISO') + '% | PICOS ' + pct('PICOS') +
      '% | JS ' + pct('JS') + '% | EXTERNO ' + pct('EXTERNO') + '% | MEMORIA ' + pct('MEMORIA') + '% | PARADA ' + pct('PARADA') +
      '% => ' + txt + ' (heuristica)');
  }

  function verdict(t) {
    var r = classify(t);
    if (r.cat === 'CURTA') { return; }
    AG.sec[r.cat] += r.wall;
    AG.total += r.wall;
    log('VEREDITO mapa=' + ST.mapId + ' "' + mapName(ST.mapId) + '" cat=' + r.cat + ' fps=' + r.fps.toFixed(1) +
      ' quadro_ms=' + r.interval.toFixed(1) + ' cena_ms=' + r.cena.toFixed(1) +
      ' (logica=' + r.logic.toFixed(1) + ' sprites=' + r.vis.toFixed(1) + ' outros=' + r.outros.toFixed(1) + ')' +
      ' externo_ms=' + r.externo.toFixed(1) + ' folga_js=' + r.folga + '%' +
      ' lentos=' + (r.slowFrac * 100).toFixed(1) + '% janela=' + r.wall.toFixed(0) + 's | ' + r.msg);
    conclude(t);
  }

  function report(t) {
    var n = ST.winFrames;
    if ((n > 0 || ST.gapCount > 0) && ST.winStart !== null) {
      var activeSecs = ST.activeMs / 1000;
      var fps = activeSecs > 0 ? (ST.activeFrames / activeSecs) : 0;
      var d = n > 0 ? n : 1;
      log('mapa=' + ST.mapId + ' "' + mapName(ST.mapId) + '" fps=' + fps.toFixed(1) +
        ' logica_ms=' + (ST.logicSum / d).toFixed(2) + '/' + ST.logicMax.toFixed(1) +
        ' visual_ms=' + (ST.visSum / d).toFixed(2) + '/' + ST.visMax.toFixed(1) +
        ' cena_ms=' + (ST.sceneFrames > 0 ? (ST.sceneSum / ST.sceneFrames).toFixed(2) : 'n/d') + '/' + ST.sceneMax.toFixed(1) +
        ' lentos(>25ms)=' + ST.slow + '/' + n +
        ' sprites=' + ST.sprites + ' pulados_media=' + (ST.skipSum / d).toFixed(1) +
        ' skip=' + skipState() +
        ' parado=' + (ST.gapSum / 1000).toFixed(1) + 's(' + ST.gapCount + 'x,max ' + (ST.gapMax / 1000).toFixed(1) + 's)' +
        (ST.outFrames > 0 ? (' fora_da_cena=' + ST.outFrames + 'f/' + (ST.outMs / 1000).toFixed(1) + 's') : '') +
        ' livre_min=' + (ST.memFreeMin === null ? 'n/d' : (ST.memFreeMin + 'MB')) + ' ' + memText());
      try { verdict(t); } catch (e) { fail(MOD.profiler, 'veredito', e); }
    }
    resetWindow(t);
  }

  function onMapChange(id, n) {
    var t = now();
    if (!MOD.profiler.disabled && ST.winFrames >= 30) { report(t); } else { resetWindow(t); }
    ST.mapId = id;
    ST.mapFrames = 0;
    ST.sprites = n;
    if (!MOD.profiler.disabled) {
      var est;
      if (!CFG.skip) { est = 'desligado'; }
      else if (MOD.skip.disabled) { est = 'DESLIGADO_POR_ERRO'; }
      else if (n < CFG.minSprites) { est = 'em_espera(poucos sprites)'; }
      else { est = 'elegivel'; }
      log('entrou no mapa=' + id + ' "' + mapName(id) + '" sprites=' + n + ' skip=' + est);
    }
  }

  // -------------------------------------------- checagem de seguranca da cena
  function transformOk(o, shiftMax) {
    if (!o || !o.scale) { return false; }
    if (Math.abs(num(o.scale.x) - 1) > 0.0001) { return false; }
    if (Math.abs(num(o.scale.y) - 1) > 0.0001) { return false; }
    if (num(o.rotation) !== 0) { return false; }
    if (Math.abs(num(o.x)) > shiftMax || Math.abs(num(o.y)) > shiftMax) { return false; }
    return true;
  }

  // Devolve '' se for seguro pular sprites neste frame; senao, o motivo.
  function checkScene(ss) {
    if (typeof Graphics === 'undefined' || !Graphics) { return 'Graphics ausente'; }
    var W = Math.max(num(Graphics.width), num(Graphics.boxWidth));
    var H = Math.max(num(Graphics.height), num(Graphics.boxHeight));
    if (W <= 0 || H <= 0) { return 'tamanho da tela desconhecido'; }
    if (typeof $gameMap === 'undefined' || !$gameMap) { return 'sem mapa'; }
    var tw = (typeof $gameMap.tileWidth === 'function') ? num($gameMap.tileWidth()) : 48;
    var th = (typeof $gameMap.tileHeight === 'function') ? num($gameMap.tileHeight()) : 48;
    if (tw <= 0 || th <= 0) { return 'tile invalido'; }
    if (typeof $gameScreen !== 'undefined' && $gameScreen && typeof $gameScreen.zoomScale === 'function') {
      if (Math.abs(num($gameScreen.zoomScale()) - 1) > 0.0001) { return 'zoom do jogo ativo'; }
    }
    var scene = (typeof SceneManager !== 'undefined' && SceneManager) ? SceneManager._scene : null;
    if (!scene) { return 'cena desconhecida'; }
    var o = ss;
    var i = 0;
    var achou = false;
    while (o && i < 8) {
      if (!transformOk(o, 24)) { return 'transformacao em ' + nameOf(o); }
      if (o === scene) { achou = true; break; }
      o = o.parent;
      i++;
    }
    if (!achou) { return 'spriteset fora da cena'; }
    if (!transformOk(ss._tilemap, 24)) { return 'transformacao no tilemap'; }
    ctx.W = W;
    ctx.H = H;
    ctx.mX = CFG.marginTiles * tw;
    ctx.mY = CFG.marginTiles * th;
    return '';
  }

  function inScene(ss) {
    try {
      var scene = (typeof SceneManager !== 'undefined' && SceneManager) ? SceneManager._scene : null;
      if (!scene) { return true; }
      var o = ss;
      var i = 0;
      while (o && i < 8) {
        if (o === scene) { return true; }
        o = o.parent;
        i++;
      }
      return false;
    } catch (e) {
      return true;
    }
  }

  function evaluate(ss) {
    ST.why = '';
    if (!ST.inScene) { ST.why = 'spriteset fora da cena'; return false; }
    if (ST.mapFrames <= CFG.warmup) { ST.why = 'aquecimento'; return false; }
    if (ST.sprites < CFG.minSprites) { ST.why = 'poucos sprites'; return false; }
    var why = checkScene(ss);
    if (why) { ST.why = why; return false; }
    return true;
  }

  function prepareFrame(ss) {
    ctx.on = false;
    if (MOD.core.disabled) { return; }
    try {
      ST.frame++;
      ST.inScene = inScene(ss);
      var n = (ss && ss._characterSprites) ? ss._characterSprites.length : 0;
      if (ST.inScene) {
        var id = -1;
        if (typeof $gameMap !== 'undefined' && $gameMap && typeof $gameMap.mapId === 'function') { id = $gameMap.mapId(); }
        if (id !== ST.mapId) { onMapChange(id, n); }
        ST.sprites = n;
        ST.mapFrames++;
      }
      if (!MOD.skip.disabled) { ctx.on = evaluate(ss); }
    } catch (e) {
      ctx.on = false;
      fail(MOD.core, 'prepareFrame', e);
    }
  }

  function afterFrame(t0) {
    var skippedLast = ST.skippedNow;
    ST.skippedNow = 0;
    var frameLogic = ST.frameLogic;
    ST.frameLogic = 0;
    if (MOD.core.disabled || MOD.profiler.disabled) { return; }
    try {
      var t = now();
      var dt = (ST.lastEnd === null) ? 0 : (t - ST.lastEnd);
      ST.lastEnd = t;
      sampleMem(t);
      if (!ST.inScene) {
        ST.outFrames++;
        ST.outMs += dt;
        return;
      }
      if (dt > 250) {
        ST.gapSum += dt;
        ST.gapCount++;
        if (dt > ST.gapMax) { ST.gapMax = dt; }
        if (dt >= 1000) { logStall(dt, t); }
      } else {
        ST.activeMs += dt;
        ST.activeFrames++;
      }
      var vis = t - t0;
      ST.visSum += vis;
      if (vis > ST.visMax) { ST.visMax = vis; }
      ST.skipSum += skippedLast;
      ST.winFrames++;
      if (frameLogic + vis > 25) { ST.slow++; }
      if (ST.winStart === null) { ST.winStart = t; }
      else if (t - ST.winStart >= CFG.logSec * 1000) { report(t); }
    } catch (e) {
      fail(MOD.profiler, 'afterFrame', e);
    }
  }

  // ------------------------------------------------- nivel 2A: pular sprites
  function callBool(obj, nome) {
    return (obj && typeof obj[nome] === 'function') ? !!obj[nome]() : false;
  }

  function hasNoSkipTag(ch) {
    var ev = (typeof ch.event === 'function') ? ch.event() : null;
    var note = (ev && typeof ev.note === 'string') ? ev.note : '';
    return note.toLowerCase().indexOf('<noskip>') >= 0;
  }

  function decideSkip(sp) {
    try {
      if (!sp.__nmKnown) { return false; }   // so pula depois de a imagem ter carregado
      var ch = sp._character;
      if (!ch || typeof Game_Event === 'undefined' || !(ch instanceof Game_Event)) { return false; }
      if (sp.__nmNoSkip === undefined) { sp.__nmNoSkip = hasNoSkipTag(ch); }
      if (sp.__nmNoSkip) { return false; }
      if (sp._balloonSprite) { return false; }
      if (callBool(sp, 'isAnimationPlaying')) { return false; }
      if (callBool(ch, 'isAnimationPlaying') || callBool(ch, 'isBalloonPlaying')) { return false; }
      if (CFG.heartbeat > 0) {
        if (sp.__nmId === undefined) { sp.__nmId = ++idSeq; }
        if ((ST.frame + sp.__nmId) % CFG.heartbeat === 0) { return false; }
      }
      var sx = ch.screenX();
      var sy = ch.screenY();
      if (typeof sx !== 'number' || typeof sy !== 'number' || sx !== sx || sy !== sy) { return false; }
      var w = num(sp.width);
      var h = num(sp.height);
      var hw = w / 2;
      var foraX = (sx + hw < -ctx.mX) || (sx - hw > ctx.W + ctx.mX);
      var foraY = (sy < -ctx.mY) || (sy - h > ctx.H + ctx.mY);
      return foraX || foraY;
    } catch (e) {
      fail(MOD.skip, 'decidir', e);
      return false;
    }
  }

  // Confere se o sprite esta onde o MV padrao colocaria. Se nao estiver,
  // algum plugin mexe nas coordenadas e o modulo se desliga.
  function calibrate(sp) {
    var ch = sp._character;
    if (!ch || typeof Game_Event === 'undefined' || !(ch instanceof Game_Event)) { return; }
    if (sp.__nmId === undefined) { sp.__nmId = ++idSeq; }
    if ((ST.frame + sp.__nmId) % 20 !== 0) { return; }
    var ex = ch.screenX();
    var ey = ch.screenY();
    if (Math.abs(num(sp.x) - ex) > 2 || Math.abs(num(sp.y) - ey) > 2) {
      ST.calibBad++;
      log('AVISO: posicao do sprite difere do padrao do MV (sprite=' + Math.round(num(sp.x)) + ',' +
        Math.round(num(sp.y)) + ' esperado=' + ex + ',' + ey + ') ' + ctxInfo());
      if (ST.calibBad >= 3) {
        disable(MOD.skip, 'sprites fora das coordenadas padrao do MV; plugin de camera ou posicao detectado');
      }
    }
  }

  function postUpdate(sp) {
    try {
      if (!sp.__nmKnown) {
        var b = sp.bitmap;
        if (!b || typeof b.isReady !== 'function' || b.isReady()) { sp.__nmKnown = true; }
      }
      calibrate(sp);
    } catch (e) {
      fail(MOD.skip, 'pos-atualizacao', e);
    }
  }

  // --------------------------------------------------------------- instalacao
  var okSS = patch(typeof Spriteset_Map !== 'undefined' ? Spriteset_Map : null, 'update', function (orig) {
    return function () {
      if (MOD.core.disabled) { return orig.apply(this, arguments); }
      var t0 = now();
      prepareFrame(this);
      try {
        return orig.apply(this, arguments);
      } finally {
        ctx.on = false;
        afterFrame(t0);
      }
    };
  });

  var okGM = patch(typeof Game_Map !== 'undefined' ? Game_Map : null, 'update', function (orig) {
    return function () {
      if (MOD.core.disabled || MOD.profiler.disabled) { return orig.apply(this, arguments); }
      var t0 = now();
      try {
        return orig.apply(this, arguments);
      } finally {
        try {
          var d = now() - t0;
          ST.frameLogic += d;
          ST.logicSum += d;
          if (d > ST.logicMax) { ST.logicMax = d; }
        } catch (e) { fail(MOD.profiler, 'logica', e); }
      }
    };
  });

  var okSC = false;
  if (CFG.profiler) {
    okSC = patch(typeof Scene_Map !== 'undefined' ? Scene_Map : null, 'update', function (orig) {
      return function () {
        if (MOD.core.disabled || MOD.profiler.disabled) { return orig.apply(this, arguments); }
        var t0 = now();
        try {
          return orig.apply(this, arguments);
        } finally {
          try {
            var d = now() - t0;
            ST.sceneSum += d;
            ST.sceneFrames++;
            if (d > ST.sceneMax) { ST.sceneMax = d; }
          } catch (e) { fail(MOD.profiler, 'cena', e); }
        }
      };
    });
  }

  var okSP = false;
  if (CFG.skip) {
    okSP = patch(typeof Sprite_Character !== 'undefined' ? Sprite_Character : null, 'update', function (orig) {
      try {
        if (String(orig).indexOf('updateBitmap') < 0) {
          log('AVISO: Sprite_Character.update ja foi modificado por outro plugin; o pulo tambem pula essa logica para sprites fora da tela.');
        }
      } catch (e) { }
      return function () {
        if (MOD.skip.disabled || MOD.core.disabled) { return orig.apply(this, arguments); }
        if (ctx.on && decideSkip(this)) {
          try { this.visible = false; } catch (e) { }
          ST.skippedNow++;
          this.__nmSkipped = true;
          return;
        }
        var r;
        if (this.__nmSkipped === true) {
          // Voltando de um pulo: se algo estourar aqui, desliga o modulo e repete normal.
          this.__nmSkipped = false;
          try {
            r = orig.apply(this, arguments);
          } catch (e) {
            fail(MOD.skip, 'retomada de sprite', e, true);
            r = orig.apply(this, arguments);
          }
        } else {
          r = orig.apply(this, arguments);
        }
        postUpdate(this);
        return r;
      };
    });
    if (!okSP) { MOD.skip.disabled = true; }
  }

  try {
    if (typeof window !== 'undefined' && window && typeof window.addEventListener === 'function') {
      window.addEventListener('error', function (ev) {
        try {
          var m = (ev && ev.message) ? ev.message : String(ev);
          var f = (ev && ev.filename) ? (' arquivo=' + ev.filename + ':' + (ev.lineno || '')) : '';
          log('ERRO GLOBAL detectado (skip=' + skipState() + ') msg=' + m + f + ' ' + ctxInfo());
        } catch (e2) { }
      });
    }
  } catch (e) { }

  log('v' + VERSION + ' carregado | ' + engineName() +
    ' | profiler=' + (MOD.profiler.disabled ? 'off' : 'on') +
    ' | skipOffscreen=' + (CFG.skip ? ('LIGADO (minSprites=' + CFG.minSprites + ' margem=' + CFG.marginTiles +
      ' tiles heartbeat=' + CFG.heartbeat + ')') : 'desligado') +
    ' | ganchos: spriteset=' + okSS + ' mapa=' + okGM + ' cena=' + okSC + (CFG.skip ? (' sprite=' + okSP) : ''));

  // CORRECAO PortLans (log projeto de teste MV 4): o MV cria 100 Sprite_Picture e
  // atualiza todos por frame, mesmo com ~90 vazios. Pula o update quando
  // nao ha picture e o sprite ja foi limpo (um update completo ainda roda
  // apos a remocao, para nao deixar Spine fantasma). Visual inalterado.
  try {
    if (typeof Sprite_Picture !== 'undefined' && Sprite_Picture.prototype &&
        !Sprite_Picture.prototype.__nmSkipEmpty) {
      var _nmPicUpdate = Sprite_Picture.prototype.update;
      Sprite_Picture.prototype.update = function () {
        var pic = null;
        try { pic = this.picture(); } catch (e) { return _nmPicUpdate.apply(this, arguments); }
        if (pic) {
          this.__nmEmptyClean = false;
        } else if (this.__nmEmptyClean && !this.bitmap && !this.visible) {
          return;
        }
        var r = _nmPicUpdate.apply(this, arguments);
        if (!pic) this.__nmEmptyClean = true;
        return r;
      };
      Sprite_Picture.prototype.__nmSkipEmpty = true;
    }
  } catch (e) { }
})();
'''


def cmd_diag(www):
    p = os.path.join(www, "js", "plugins.js")
    if not os.path.isfile(p):
        print("      AVISO: js/plugins.js ausente; --diag ignorado.")
        return
    txt, enc = ler_texto_enc(p)
    loc = localizar_plugins(txt)
    if not loc:
        print("      AVISO: nao foi possivel localizar $plugins em plugins.js; --diag ignorado.")
        return
    ini, fim = loc
    lista = lista_de_texto(txt[ini:fim + 1])
    pdir = os.path.join(www, "js", "plugins")
    os.makedirs(pdir, exist_ok=True)
    with open(os.path.join(pdir, "NM_PortFix.js"), "w", encoding="utf-8", newline="\n") as f:
        f.write(JS_DIAG)
    if any(x.get("name") == "NM_PortFix" for x in lista):
        print("      NM_PortFix ja estava registrado em plugins.js.")
        return
    corpo = _limpar_json(txt[ini + 1:fim]).rstrip()
    sep = "" if (corpo == "" or corpo.endswith(",")) else ","
    novo = '{"name":"NM_PortFix","status":true,"description":"","parameters":{}}'
    texto_novo = txt[:fim] + sep + "\n" + novo + "\n" + txt[fim:]
    loc2 = localizar_plugins(texto_novo)
    verif = lista_de_texto(texto_novo[loc2[0]:loc2[1] + 1]) if loc2 else []
    if not any(x.get("name") == "NM_PortFix" for x in verif) or len(verif) != len(lista) + 1:
        print("      AVISO: validacao do plugins.js falhou apos inserir NM_PortFix; arquivo mantido intacto.")
        return
    with open(p, "w", encoding=enc, newline="") as f:
        f.write(texto_novo)
    print("      NM_PortFix registrado em plugins.js (insercao textual; demais bytes preservados).")



def cmd_optimizer(www):
    pjs = os.path.join(www, "js", "plugins.js")
    if not os.path.isfile(pjs):
        print("      AVISO: js/plugins.js nao encontrado; NM_PortOptimizer ignorado.")
        return
    pdir = os.path.join(www, "js", "plugins")
    os.makedirs(pdir, exist_ok=True)
    opt_path = os.path.join(pdir, "NM_PortOptimizer.js")
    with open(opt_path, "w", encoding="utf-8", newline="\n") as f:
        f.write(JS_OPTIMIZER.lstrip("\n"))

    p_txt = open(pjs, "r", encoding="utf-8-sig").read()
    loc = localizar_plugins(p_txt)
    if not loc:
        print("      AVISO: formato inesperado em js/plugins.js; NM_PortOptimizer nao registrado.")
        return

    ini, fim = loc
    trecho = p_txt[ini + 1:fim]
    pos = 0
    while pos < len(trecho):
        while pos < len(trecho) and (trecho[pos].isspace() or trecho[pos] == ','):
            pos += 1
        if pos >= len(trecho):
            break
        if trecho[pos] != '{':
            print("      AVISO: entrada inesperada em plugins.js; NM_PortOptimizer mantido sem alteracao.")
            return
        obj_ini = pos
        nivel = 0
        j = pos
        while j < len(trecho):
            c = trecho[j]
            if c in "\"'":
                j = _pular_string(trecho, j, c) + 1
                continue
            if c == '{':
                nivel += 1
            elif c == '}':
                nivel -= 1
                if nivel == 0:
                    break
            j += 1
        if nivel != 0:
            print("      AVISO: objeto incompleto em plugins.js; NM_PortOptimizer mantido sem alteracao.")
            return
        obj_fim = j + 1
        bruto = trecho[obj_ini:obj_fim]
        try:
            item = json.loads(_limpar_json(bruto))
        except Exception:
            print("      AVISO: nao foi possivel ler uma entrada de plugins.js; NM_PortOptimizer mantido sem alteracao.")
            return
        if isinstance(item, dict) and item.get("name") == "NM_PortOptimizer":
            params = item.get("parameters")
            if not isinstance(params, dict):
                params = {}
                item["parameters"] = params
            params["skipOffscreen"] = "true"
            atualizado = json.dumps(item, ensure_ascii=False, separators=(",", ":"))
            novo_txt = trecho[:obj_ini] + atualizado + trecho[obj_fim:]
            with open(pjs, "w", encoding="utf-8", newline="\n") as f:
                f.write(p_txt[:ini + 1] + novo_txt + p_txt[fim:])
            print("      NM_PortOptimizer ja registrado: skipOffscreen corrigido para true; demais parametros preservados.")
            return
        pos = obj_fim

    entrada = '{"name":"NM_PortOptimizer","status":true,"description":"","parameters":{"skipOffscreen":"true","minSprites":"15","marginTiles":"4","heartbeatFrames":"120","warmupFrames":"10","logEverySec":"15","maxErrors":"3","profiler":"true"}}'
    sep = ",\n" if trecho.strip() and not trecho.rstrip().endswith(",") else "\n"
    novo_txt = p_txt[:fim] + sep + entrada + p_txt[fim:]
    with open(pjs, "w", encoding="utf-8", newline="\n") as f:
        f.write(novo_txt)
    print("      NM_PortOptimizer.js injetado e ativado (skipOffscreen=true).")



def cmd_memoryui(www):
    pjs = os.path.join(www, "js", "plugins.js")
    if not os.path.isfile(pjs):
        print("      AVISO: js/plugins.js nao encontrado; NM_PortMemoryUI ignorado.")
        return
    pdir = os.path.join(www, "js", "plugins")
    os.makedirs(pdir, exist_ok=True)
    with open(os.path.join(pdir, "NM_PortMemoryUI.js"), "w", encoding="utf-8", newline="\n") as f:
        f.write(JS_MEMORY_UI.lstrip("\n"))
    raw = open(pjs, "r", encoding="utf-8-sig").read()
    loc = localizar_plugins(raw)
    if not loc:
        print("      AVISO: formato inesperado em plugins.js; NM_PortMemoryUI nao registrado.")
        return
    ini, fim = loc
    trecho = raw[ini + 1:fim]
    # Se ja existe, atualiza somente os parametros deste plugin.
    pos = 0
    while pos < len(trecho):
        while pos < len(trecho) and (trecho[pos].isspace() or trecho[pos] == ','):
            pos += 1
        if pos >= len(trecho): break
        if trecho[pos] != '{':
            print("      AVISO: entrada inesperada em plugins.js; registro do MemoryUI ignorado.")
            return
        st = pos; depth = 0; j = pos
        while j < len(trecho):
            if trecho[j] in "\\\"'":
                j = _pular_string(trecho, j, trecho[j]) + 1
                continue
            if trecho[j] == '{': depth += 1
            elif trecho[j] == '}':
                depth -= 1
                if depth == 0: break
            j += 1
        if depth != 0: return
        en = j + 1
        try: item = json.loads(_limpar_json(trecho[st:en]))
        except Exception:
            print("      AVISO: nao foi possivel validar plugins.js; MemoryUI nao registrado.")
            return
        if isinstance(item, dict) and item.get("name") == "NM_PortMemoryUI":
            item["status"] = True
            params = item.get("parameters")
            if not isinstance(params, dict): params = {}; item["parameters"] = params
            params.setdefault("enabled", "true")
            params.setdefault("logEverySec", "15")
            params.setdefault("maxErrors", "3")
            novo = trecho[:st] + json.dumps(item, ensure_ascii=False, separators=(",", ":")) + trecho[en:]
            with open(pjs, "w", encoding="utf-8", newline="\n") as f: f.write(raw[:ini+1] + novo + raw[fim:])
            print("      NM_PortMemoryUI atualizado e ativado; parametros existentes preservados.")
            return
        pos = en
    entrada = '{"name":"NM_PortMemoryUI","status":true,"description":"Diagnostico visual e memoria PMJS","parameters":{"enabled":"true","logEverySec":"15","maxErrors":"3"}}'
    sep = ",\n" if trecho.strip() and not trecho.rstrip().endswith(",") else "\n"
    novo = raw[:fim] + sep + entrada + raw[fim:]
    with open(pjs, "w", encoding="utf-8", newline="\n") as f: f.write(novo)
    print("      NM_PortMemoryUI.js instalado e ativado (relatorios no log do PMJS).")



def cmd_scenememory(www):
    pjs = os.path.join(www, "js", "plugins.js")
    if not os.path.isfile(pjs):
        print("      AVISO: js/plugins.js nao encontrado; NM_PortSceneMemory ignorado.")
        return
    pdir = os.path.join(www, "js", "plugins")
    os.makedirs(pdir, exist_ok=True)
    with open(os.path.join(pdir, "NM_PortSceneMemory.js"), "w", encoding="utf-8", newline="\n") as f:
        f.write(JS_SCENEMEMORY.lstrip("\n"))
    raw = open(pjs, "r", encoding="utf-8-sig").read()
    loc = localizar_plugins(raw)
    if not loc:
        print("      AVISO: formato inesperado em plugins.js; SceneMemory nao registrado.")
        return
    ini, fim = loc
    trecho = raw[ini + 1:fim]
    params_v11 = {"enabled": "true", "logIntervalSec": "15", "logSceneTransitions": "true", "logImageLoads": "true", "verbose": "false"}
    if re.search(r'"name"\s*:\s*"NM_PortSceneMemory"', trecho):
        def _upd_sm(m):
            try:
                obj = json.loads(_limpar_json(m.group(0)))
                if isinstance(obj, dict) and obj.get("name") == "NM_PortSceneMemory":
                    obj["status"] = True
                    obj["description"] = "Diagnostico seguro de memoria/cenas v1.1"
                    obj["parameters"] = params_v11
                    return json.dumps(obj, ensure_ascii=False, separators=(",", ":"))
            except Exception:
                pass
            return m.group(0)
        novo_trecho = re.sub(r'\{[^{}]*"name"\s*:\s*"NM_PortSceneMemory"[^{}]*\}', _upd_sm, trecho, count=1)
        with open(pjs, "w", encoding="utf-8", newline="\n") as f:
            f.write(raw[:ini + 1] + novo_trecho + raw[fim:])
        print("      NM_PortSceneMemory atualizado para v1.1 em plugins.js (modo diagnostico seguro).")
        return
    entrada = json.dumps({"name": "NM_PortSceneMemory", "status": True, "description": "Diagnostico seguro de memoria/cenas v1.1", "parameters": params_v11}, ensure_ascii=False, separators=(",", ":"))
    sep = ",\n" if trecho.strip() and not trecho.rstrip().endswith(",") else "\n"
    with open(pjs, "w", encoding="utf-8", newline="\n") as f:
        f.write(raw[:fim] + sep + entrada + raw[fim:])
    print("      NM_PortSceneMemory v1.1 instalado e ativado (modo diagnostico seguro).")


JS_SAFEBOOST = r'''
//=============================================================================
// NM_PortSafeBoost.js v1.0 - Otimizacoes seguras de desempenho (H700 / 1GB RAM)
// Nao altera logica, saves, eventos, colisoes ou cache ativo do jogo.
//=============================================================================
/*:
 * @plugindesc v1.0 Otimizacoes seguras de GC WebGL/V8 sem alterar o jogo.
 * @author PortLans
 * @param enabled
 * @default true
 * @param pixiGcIdleFrames
 * @default 1800
 * @param gcOnMapChange
 * @default true
 */
(function () {
  'use strict';
  var NAME = 'NM_PortSafeBoost';
  var PREFIX = '[NM_PortSafeBoost] ';
  var G = (typeof window !== 'undefined') ? window : ((typeof globalThis !== 'undefined') ? globalThis : null);
  if (G && G.__NM_PortSafeBoostLoaded) return;
  if (G) G.__NM_PortSafeBoostLoaded = true;

  var P = {};
  try { if (typeof PluginManager !== 'undefined' && PluginManager.parameters) P = PluginManager.parameters(NAME) || {}; } catch (e) {}
  function bool(v, d) { return (v == null || v === '') ? d : /^(true|1|on)$/i.test(String(v)); }
  function num(v, d, lo) { var n = parseInt(v, 10); return isFinite(n) ? Math.max(lo, n) : d; }
  function log(s) { try { if (typeof console !== 'undefined' && console && console.log) console.log(PREFIX + s); } catch (e) {} }

  if (!bool(P.enabled, true)) return;
  var gcIdle = num(P.pixiGcIdleFrames, 1800, 300);
  var gcMap = bool(P.gcOnMapChange, true);
  var applied = [];

  try {
    if (typeof PIXI !== 'undefined' && PIXI.settings) {
      if (typeof PIXI.settings.GC_MAX_IDLE === 'number') {
        PIXI.settings.GC_MAX_IDLE = gcIdle;
        applied.push('PIXI.GC_MAX_IDLE=' + gcIdle);
      }
      if (typeof PIXI.settings.GC_MAX_CHECK_COUNT === 'number') {
        PIXI.settings.GC_MAX_CHECK_COUNT = 600;
        applied.push('PIXI.GC_CHECK=600');
      }
    }
  } catch (e) {}

  var lastGc = 0;
  if (gcMap && typeof Scene_Map !== 'undefined' && Scene_Map.prototype && typeof Scene_Map.prototype.onMapLoaded === 'function') {
    var _onMapLoaded = Scene_Map.prototype.onMapLoaded;
    Scene_Map.prototype.onMapLoaded = function () {
      var res = _onMapLoaded.apply(this, arguments);
      try {
        var now = Date.now();
        if (G && typeof G.gc === 'function' && (now - lastGc) >= 15000) {
          lastGc = now;
          G.gc();
        }
      } catch (e) {}
      return res;
    };
    applied.push('V8_GC_MAPA');
  }

  log('ativo v1.0 | ' + (applied.length ? applied.join(', ') : 'standby'));
})();
'''


def cmd_safeboost(www):
    pjs = os.path.join(www, "js", "plugins.js")
    if not os.path.isfile(pjs):
        return
    pdir = os.path.join(www, "js", "plugins")
    os.makedirs(pdir, exist_ok=True)
    with open(os.path.join(pdir, "NM_PortSafeBoost.js"), "w", encoding="utf-8", newline="\n") as f:
        f.write(JS_SAFEBOOST.lstrip("\n"))
    raw = open(pjs, "r", encoding="utf-8-sig").read()
    loc = localizar_plugins(raw)
    if not loc:
        return
    ini, fim = loc
    trecho = raw[ini + 1:fim]
    if re.search(r'"name"\s*:\s*"NM_PortSafeBoost"', trecho):
        print("      NM_PortSafeBoost ja registrado em plugins.js (ok).")
        return
    entrada = '{"name":"NM_PortSafeBoost","status":true,"description":"Otimizacoes seguras de GC WebGL/V8","parameters":{"enabled":"true","pixiGcIdleFrames":"1800","gcOnMapChange":"true"}}'
    sep = ",\n" if trecho.strip() and not trecho.rstrip().endswith(",") else "\n"
    with open(pjs, "w", encoding="utf-8", newline="\n") as f:
        f.write(raw[:fim] + sep + entrada + raw[fim:])
    print("      NM_PortSafeBoost.js ativado (PIXI GC WebGL + GC V8 na troca de mapa).")


def cmd_automapper(port_dir, www_dir):
    import json
    KMAP = {8:("backspace","Backspace"),9:("tab","Tab"),16:("shift","Shift"),17:("ctrl","Ctrl"),18:("alt","Alt"),20:("capslock","CapsLock"),33:("pageup","PageUp"),34:("pagedown","PageDown"),35:("end","End"),36:("home","Home"),45:("insert","Insert"),46:("delete","Delete"),186:("semicolon",";"),187:("equal","="),188:("comma",","),189:("minus","-"),190:("period","."),191:("slash","/"),192:("grave","`"),219:("leftbrace","["),220:("backslash","\\"),221:("rightbrace","]"),222:("apostrophe","'")}
    for d in range(10): KMAP[48+d] = (str(d), str(d))
    for i in range(26):
        if (65+i) not in (88,90): KMAP[65+i] = (chr(97+i), chr(65+i))
    for f in range(1,13): KMAP[111+f] = (f"f{f}", f"F{f}")
    NMAP = {v[0]:v for v in KMAP.values()}
    NMAP.update({"leftshift":("shift","Shift"),"rightshift":("shift","Shift"),"control":("ctrl","Ctrl"),"pgup":("pageup","PageUp"),"pgdn":("pagedown","PageDown"),"debug":("f9","F9 (Debug)")})
    IGN = {13,27,32,37,38,39,40,88,90}
    found, ativos = {}, set()
    def add(k, lbl, s):
        if not k: return
        found.setdefault(k, {"lbl":lbl, "src":[]})
        if s not in found[k]["src"]: found[k]["src"].append(s)
    for rel in ("js/plugins.js","js/plugins.json","plugins.json"):
        p = os.path.join(www_dir, rel)
        if not os.path.isfile(p): continue
        m = re.search(r'\[[\s\S]*\]', open(p, encoding="utf-8-sig", errors="ignore").read())
        if not m: continue
        try: plist = json.loads(m.group(0))
        except Exception: continue
        for it in plist:
            if not isinstance(it, dict) or not it.get("status"): continue
            pn = str(it.get("name","")).strip()
            if not pn or pn.lower().startswith("nm_port"): continue
            ativos.add(pn.lower()+".js")
            for pk, pv in (it.get("parameters") or {}).items():
                vs = str(pv).strip()
                if vs and len(vs)<=24 and re.search(r'(key|button|hotkey|shortcut|tecla|input|trigger|bind|dash|map|menu|quest|item|equip|skill|hud)', str(pk), re.I):
                    if vs.isdigit() and int(vs) in KMAP and int(vs) not in IGN: add(*KMAP[int(vs)], f"{pn}({pk}={vs})")
                    else:
                        tk = re.sub(r'[^a-z0-9]','',vs.lower())
                        if tk in NMAP and not tk.isdigit(): add(*NMAP[tk], f"{pn}({pk}={vs})")
    ign_js = {"rpg_core.js","rpg_managers.js","rpg_objects.js","rpg_scenes.js","rpg_sprites.js","rpg_windows.js","rmmz_core.js","rmmz_managers.js","rmmz_objects.js","rmmz_scenes.js","rmmz_sprites.js","rmmz_windows.js","pixi.js","pixi.min.js","lz-string.js","fpsmeter.js","main.js","plugins.js","nm_portoptimizer.js","nm_portmemoryui.js","nm_portfix.js","nm_portguardian.js","nm_portscenememory.js","nm_portsafeboost.js"}
    jdir = os.path.join(www_dir, "js")
    if os.path.isdir(jdir):
        for rd, _, fls in os.walk(jdir):
            for fn in sorted(fls):
                fl = fn.lower()
                if not fl.endswith(".js") or fl in ign_js or fl.startswith("effekseer"): continue
                rp = os.path.relpath(os.path.join(rd, fn), jdir).replace("\\","/")
                if rp.startswith("plugins/") and ativos and fl not in ativos: continue
                ct = open(os.path.join(rd, fn), encoding="utf-8-sig", errors="ignore").read()
                for m in re.finditer(r'Input\.keyMapper\s*\[\s*(\d{1,3})\s*\]\s*=\s*[\'"]([^\'"]+)[\'"]', ct):
                    kc = int(m.group(1))
                    if kc in KMAP and kc not in IGN: add(KMAP[kc][0], f"{KMAP[kc][1]} [{m.group(2)}]", f"{rp}:keyMapper[{kc}]")
                for m in re.finditer(r'(?:\bkeyCode|\bwhich)\s*===?\s*(\d{1,3})\b', ct):
                    kc = int(m.group(1))
                    if kc in KMAP and kc not in IGN: add(*KMAP[kc], f"{rp}:keyCode={kc}")
                for m in re.finditer(r'Input\.(?:isTriggered|isPressed|isRepeated|isLongPressed)\s*\(\s*[\'"](tab|shift|control|pageup|pagedown|debug)[\'"]\s*\)', ct, re.I):
                    add(*NMAP[m.group(1).lower()], f"{rp}:Input.{m.group(1)}")
    SLOTS = [("x","Botao X"),("y","Botao Y"),("l1","Botao L1"),("r1","Botao R1"),("l2","Botao L2"),("r2","Botao R2"),("l1_hk","Select + L1"),("r1_hk","Select + R1"),("l2_hk","Select + L2"),("r2_hk","Select + R2"),("x_hk","Select + X"),("y_hk","Select + Y")]
    keys, mapped, fora, used = list(found.keys()), [], [], set()
    for i, gk in enumerate(keys):
        if i < len(SLOTS):
            mapped.append((SLOTS[i][0], SLOTS[i][1], gk, found[gk]["lbl"], found[gk]["src"]))
            used.add(gk)
        else:
            fora.append((gk, found[gk]["lbl"], found[gk]["src"]))
    fbs = [("shift","Shift (Correr/Dash)"),("tab","Tab (Alternar/Menu)"),("pageup","PageUp (Anterior)"),("pagedown","PageDown (Proximo)")]
    fi = 0
    for si in range(len(mapped), 6):
        while fi < len(fbs) and fbs[fi][0] in used: fi += 1
        if fi < len(fbs):
            mapped.append((SLOTS[si][0], SLOTS[si][1], fbs[fi][0], fbs[fi][1], ["Padrao RPG Maker"]))
            used.add(fbs[fi][0]); fi += 1
        else:
            mapped.append((SLOTS[si][0], SLOTS[si][1], '""', "(Livre)", []))
    os.makedirs(port_dir, exist_ok=True)
    mv = {s[0]: s[2] for s in mapped}
    vazio = '""'
    gptk = ["# Auto-Mapper RG35XX 2024 (sem analogicos)","back = esc","start = space","guide = esc","hotkey = select","select = select","","up = up","down = down","left = left","right = right","","a = enter","b = esc",f"x = {mv.get('x', vazio)}",f"y = {mv.get('y', vazio)}","",f"l1 = {mv.get('l1', vazio)}",f"r1 = {mv.get('r1', vazio)}",f"l2 = {mv.get('l2', vazio)}",f"r2 = {mv.get('r2', vazio)}","","l3 = \"\"","r3 = \"\"","","# Combos com Select",f"l1_hk = {mv.get('l1_hk', vazio)}",f"r1_hk = {mv.get('r1_hk', vazio)}",f"l2_hk = {mv.get('l2_hk', vazio)}",f"r2_hk = {mv.get('r2_hk', vazio)}",f"x_hk = {mv.get('x_hk', vazio)}",f"y_hk = {mv.get('y_hk', vazio)}"]
    open(os.path.join(port_dir, "game.gptk"), "w", encoding="utf-8", newline="\n").write("\n".join(gptk)+"\n")
    leia = ["=== GUIA DE COMANDOS - ANBERNIC RG35XX 2024 ===","","[FIXOS] D-Pad=Setas | A=Enter/Z | B=Esc/X | Start=Space | Select=Modificador","","[MAPEADOS]"]
    for sk, sn, gk, lbl, srcs in mapped:
        if gk != '""': leia.append(f"  {sn:<12} -> {lbl}" + (f" ({', '.join(srcs[:2])})" if srcs else ""))
    leia += ["","=== Comandos que ficaram de fora ==="]
    if fora:
        for gk, lbl, srcs in fora: leia.append(f"  - {lbl} [{gk}]" + (f" ({', '.join(srcs[:2])})" if srcs else ""))
    else:
        leia.append("Nenhum! Todos os comandos couberam nos botoes e combos do aparelho.")
    open(os.path.join(port_dir, "LEIA_COMANDOS.txt"), "w", encoding="utf-8", newline="\n").write("\n".join(leia)+"\n")
    print(f"      Auto-Mapper RG35XX 2024: {len(keys)} tecla(s), {len(fora)} de fora -> LEIA_COMANDOS.txt")

def _objetos_plugins_array(trecho):
    """Extrai objetos de primeiro nivel do array, respeitando strings/comentarios."""
    objetos = []
    prof = 0
    inicio = -1
    i = 0
    while i < len(trecho):
        c = trecho[i]
        if c in "\"'":
            i = _pular_string(trecho, i, c) + 1
            continue
        if c == "/" and trecho[i:i+2] == "//":
            j = trecho.find("\n", i)
            i = len(trecho) if j < 0 else j + 1
            continue
        if c == "/" and trecho[i:i+2] == "/*":
            j = trecho.find("*/", i+2)
            i = len(trecho) if j < 0 else j + 2
            continue
        if c == "{":
            if prof == 0: inicio = i
            prof += 1
        elif c == "}":
            prof -= 1
            if prof == 0 and inicio >= 0:
                objetos.append((inicio, i+1))
                inicio = -1
        i += 1
    return objetos


def _estado_plugin_plugins_js(pjs, nome):
    """Retorna (encontrado, ativo, quantidade); None ativo indica estado ilegivel."""
    raw, enc = ler_texto_enc(pjs)
    loc = localizar_plugins(raw)
    if not loc: return False, None, 0
    ini, fim = loc
    trecho = raw[ini+1:fim]
    encontrados = []
    for a,b in _objetos_plugins_array(trecho):
        objtxt = trecho[a:b]
        try: obj = json.loads(_limpar_json(objtxt))
        except Exception: continue
        if isinstance(obj, dict) and obj.get("name") == nome:
            encontrados.append((a,b,obj))
    if len(encontrados) != 1:
        return bool(encontrados), None, len(encontrados)
    return True, encontrados[0][2].get("status") is True, 1


# --------------------------------------------------------------- 8. auditoria
def cmd_auditoria(dest):
    www = os.path.join(dest, "www")

    # v0.4: checa a receita MZ nativa antes das verificacoes classicas.
    try:
        plug = os.path.join(www, "js", "plugins", "NM_PortStretch.js")
        nativo = os.path.isfile(plug) and "RESOLUCAO NATIVA 640x480" in ler_texto_enc(plug)[0]
        sysj = os.path.join(www, "data", "System.json")
        cfgj = os.path.join(dest, "pmjs.config.json")
        sj = json.loads(ler_texto(sysj)) if os.path.isfile(sysj) else {}
        cj = json.loads(ler_texto(cfgj)) if os.path.isfile(cfgj) else {}
        adv = sj.get("advanced") if isinstance(sj.get("advanced"), dict) else {}
        disp = cj.get("display") if isinstance(cj.get("display"), dict) else {}
        if nativo:
            res_ok = (adv.get("screenWidth") == 640 and adv.get("screenHeight") == 480 and
                      disp.get("width") == 640 and disp.get("height") == 480)
            print(" [OK] MZ nativo 640x480 (System/pmjs)." if res_ok else
                  " [ERRO] MZ nativo: System.json/pmjs.config.json divergem de 640x480.")
            print(" [OK] CG centralizada (CG_SHIFT_X/COVER)." if
                  "CG_SHIFT_X" in ler_texto_enc(plug)[0] else
                  " [AVISO] patch de CG ausente do NM_PortStretch.")
            tile = int(sj.get("tileSize", 48) or 48)
            ruins = []
            for pasta in ("tilesets", "characters"):
                base = os.path.join(www, "img", pasta)
                if not os.path.isdir(base):
                    continue
                for fn in os.listdir(base):
                    if not fn.lower().endswith(".png"):
                        continue
                    try:
                        with Image.open(os.path.join(base, fn)) as im:
                            if im.size[0] % tile or im.size[1] % tile:
                                ruins.append(fn)
                    except Exception:
                        pass
            print(" [OK] tileSize=%d e imagens multiplos exatos." % tile if not ruins else
                  " [AVISO] %d imagem(ns) nao multiplas de tileSize=%d: %s" %
                  (len(ruins), tile, ruins[:3]))
        cmd_js_syntax(www, "0")
    except Exception as e:
        print(" [AVISO] auditoria v0.4 nao concluida: %s" % e)

    for rel in ("package.json", "pmjs.config.json", os.path.join("www", "data", "System.json")):
        jp = os.path.join(dest, rel)
        if os.path.isfile(jp):
            try:
                obj = json.loads(ler_texto(jp))
                if rel == "pmjs.config.json":
                    ap = obj.get("assetPreparation") if isinstance(obj, dict) else None
                    disp = obj.get("display") if isinstance(obj, dict) else None
                    if not isinstance(disp, dict) or not isinstance(ap, dict):
                        print(" [ERRO] pmjs.config.json sem secoes 'display' ou 'assetPreparation'.")
                    elif ap.get("pageCodec") != "lz4" or int(ap.get("workspaceBytes", 0)) > 268435456:
                        print(" [AVISO] pmjs.config.json com pageCodec/workspaceBytes fora do padrao recomendado.")
                    else:
                        print(" [OK] pmjs.config.json validado (%dx%d, codec=%s, workspace=%d MiB)."
                              % (disp.get("width", 0), disp.get("height", 0), ap.get("pageCodec"), int(ap.get("workspaceBytes", 0)) // 1048576))
            except Exception as e:
                print(" [ERRO] JSON invalido em %s: %s" % (rel, e))
    for rel in ("index.html", os.path.join("js", "plugins.js"), os.path.join("data", "System.json")):
        if not os.path.isfile(os.path.join(www, rel)):
            print(" [AVISO] Arquivo essencial ausente: www/%s" % rel)
    if not os.path.isfile(os.path.join(dest, "game.gptk")):
        print(" [AVISO] game.gptk ausente.")

    pj = os.path.join(www, "js", "plugins.js")
    if os.path.isfile(pj):
        try:
            encontrado, ativo, qtd = _estado_plugin_plugins_js(pj, "NM_PortGuardian")
            if encontrado and ativo is True:
                print(" [OK] NM_PortGuardian ativo (status=true no plugins.js).")
            elif encontrado and ativo is False:
                print(" [ERRO] NM_PortGuardian esta registrado, mas DESATIVADO (status=false).")
            elif encontrado:
                print(" [ERRO] NM_PortGuardian possui %d entradas ou status ambiguo; verificar plugins.js." % qtd)
            else:
                print(" [AVISO] NM_PortGuardian ausente do plugins.js (--no-guard?).")
        except Exception as e:
            print(" [AVISO] Nao foi possivel validar NM_PortGuardian: %s" % e)
    dups = []
    audio_exts = {}
    webp_sobra = 0
    for root, dirs, files in os.walk(www):
        vistos = {}
        for nome in dirs + files:
            low = nome.lower()
            if low in vistos and vistos[low] != nome:
                dups.append(os.path.relpath(os.path.join(root, nome), www))
            vistos[low] = nome
        rel = os.path.relpath(root, www).replace("\\", "/")
        if rel == "audio" or rel.startswith("audio/"):
            for f in files:
                ext = os.path.splitext(f)[1].lower()
                audio_exts[ext] = audio_exts.get(ext, 0) + 1
        if rel == "img" or rel.startswith("img/"):
            webp_sobra += sum(1 for f in files if f.lower().endswith(".webp"))
    if dups:
        print(" [AVISO] %d itens duplicados apenas por maiusculas/minusculas (ex.: %s)." % (len(dups), dups[0]))
    else:
        print(" [OK] Nenhuma colisao de maiusculas/minusculas em www/.")
    if webp_sobra:
        print(" [AVISO] %d arquivos .webp ainda presentes em img/." % webp_sobra)
    if audio_exts:
        resumo = ", ".join("%s:%d" % (k, v) for k, v in sorted(audio_exts.items()))
        print(" [INFO] Formatos de audio encontrados: %s" % resumo)
        if ".wav" in audio_exts or ".mp3" in audio_exts:
            print(" [AVISO] Existem arquivos .wav/.mp3 em audio/ (prefira .ogg/.m4a no pmjs).")

    sys_p = os.path.join(www, "data", "System.json")
    lido = False
    faltando = []
    if os.path.isfile(sys_p):
        try:
            sdata = json.loads(ler_texto(sys_p))
            lido = True
            for chave in ("titleBgm", "battleBgm", "victoryMe", "defeatMe", "gameoverMe"):
                item = sdata.get(chave)
                if isinstance(item, dict) and item.get("name"):
                    sub = "me" if chave.endswith("Me") else "bgm"
                    base = os.path.join(www, "audio", sub, item["name"])
                    if not (os.path.isfile(base + ".ogg") or os.path.isfile(base + ".m4a")):
                        faltando.append("audio/%s/%s.(ogg|m4a)" % (sub, item["name"]))
        except Exception:
            lido = False
    if not lido:
        print(" [AVISO] Nao foi possivel verificar as referencias de audio (System.json ilegivel/ausente).")
    elif faltando:
        print(" [AVISO] Referencias de audio ausentes no System.json: %s" % ", ".join(faltando[:5]))
    else:
        print(" [OK] Referencias principais de audio do System.json verificadas.")

    if HAS_PIL:
        grandes = []
        for pasta in ("pictures", "parallaxes", "titles1", "titles2", "battlebacks1", "battlebacks2"):
            base = os.path.join(www, "img", pasta)
            if not os.path.isdir(base):
                continue
            for root, _, files in os.walk(base):
                for f in files:
                    if f.lower().endswith(".png"):
                        try:
                            with Image.open(os.path.join(root, f)) as im:
                                if max(im.size) > 2048:
                                    grandes.append("%s (%dx%d)" % (f, im.size[0], im.size[1]))
                        except Exception:
                            pass
        if grandes:
            print(" [AVISO] %d imagem(ns) >2048px (ex.: %s); risco de RAM/textura no H700 - considere redimensionar." % (len(grandes), grandes[0]))


# ------------------------------------------------ 4b. imagens com assinatura errada
def _assinatura_img(caminho):
    try:
        with open(caminho, "rb") as fh:
            h = fh.read(16)
    except OSError:
        return "ilegivel"
    if not h:
        return "vazio"
    if h[:8] == b"\x89PNG\r\n\x1a\n":
        return "png"
    if h[:4] == b"RIFF" and h[8:12] == b"WEBP":
        return "webp"
    if h[:3] == b"\xff\xd8\xff":
        return "jpeg"
    if h[:6] in (b"GIF87a", b"GIF89a"):
        return "gif"
    if h[:2] == b"BM":
        return "bmp"
    if h[:5] == b"RPGMV":
        return "criptografado"
    return "desconhecido"


def cmd_sanear_imagens(img_dir, jobs):
    """Arquivos .png que NAO sao PNG (WebP/JPEG renomeados) quebram o pmjs ('Not a PNG file')
    e deixam o jogo preso no boot. Converte-os de verdade para PNG, no mesmo nome."""
    suspeitos = []
    total = 0
    for root, _, files in os.walk(img_dir):
        for f in files:
            if not f.lower().endswith(".png"):
                continue
            total += 1
            p = os.path.join(root, f)
            sig = _assinatura_img(p)
            if sig != "png":
                suspeitos.append((p, sig))
    if not suspeitos:
        print("      Assinaturas de imagem OK: %d .png verificados, todos PNG de verdade." % total)
        return []
    print("      %d de %d .png NAO sao PNG de verdade (ex.: %s -> %s). Corrigindo..."
          % (len(suspeitos), total, os.path.relpath(suspeitos[0][0], img_dir), suspeitos[0][1]))
    dwebp = shutil.which("dwebp")

    def corrigir(item):
        p, sig = item
        if sig in ("criptografado", "vazio", "ilegivel"):
            return False, "%s (%s)" % (os.path.relpath(p, img_dir), sig)
        tmp = p + ".__fix.png"
        try:
            feito = False
            if HAS_PIL:
                try:
                    with Image.open(p) as im:
                        im.load()
                        modo = im.mode if im.mode in ("RGBA", "RGB", "LA", "L", "P") else "RGBA"
                        im.convert(modo if modo != "P" else "RGBA").save(tmp, "PNG")
                    feito = True
                except Exception:
                    feito = False
            if not feito and sig == "webp" and dwebp:
                subprocess.run([dwebp, p, "-o", tmp], check=True,
                               stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
                feito = True
            if not feito:
                return False, "%s (%s; sem decodificador)" % (os.path.relpath(p, img_dir), sig)
            ok, motivo = _png_ok(tmp)
            if not ok:
                os.remove(tmp)
                return False, "%s (PNG gerado invalido: %s)" % (os.path.relpath(p, img_dir), motivo)
            os.replace(tmp, p)
            return True, None
        except Exception as e:
            try:
                if os.path.isfile(tmp):
                    os.remove(tmp)
            except OSError:
                pass
            return False, "%s (%s)" % (os.path.relpath(p, img_dir), e)

    barra = Barra(len(suspeitos), "sanear png ")
    ok = 0
    falhas = []
    feitos = 0
    fixed = []
    with ThreadPoolExecutor(max_workers=max(1, jobs)) as ex:
        for item, (sucesso, erro) in zip(suspeitos, ex.map(corrigir, suspeitos)):
            feitos += 1
            if sucesso:
                ok += 1
                fixed.append(item[0])
            else:
                falhas.append(erro)
            barra.passo(feitos)
    print("      Imagens corrigidas para PNG real: %d/%d." % (ok, len(suspeitos)))
    for e in falhas[:6]:
        print("      AVISO: nao recuperada: %s" % e)
    if len(falhas) > 6:
        print("      AVISO: +%d nao recuperadas omitidas." % (len(falhas) - 6))
    crit = [e for e in falhas if e.replace("\\", "/").startswith("system/")]
    if crit:
        print(" [ERRO] %d imagem(ns) de img/system irrecuperavel(is): o jogo pode travar no boot (o Guardian tenta contornar)." % len(crit))
    return fixed


# ------------------------------------------------ 5b. perfil + Guardian
def cmd_perfil(www):
    imgs = 0
    tam = 0
    base = os.path.join(www, "img")
    for root, _, files in os.walk(base):
        for f in files:
            if f.lower().endswith((".png", ".webp", ".jpg", ".jpeg")):
                imgs += 1
                try:
                    tam += os.path.getsize(os.path.join(root, f))
                except OSError:
                    pass
    mapas = 0
    dd = os.path.join(www, "data")
    if os.path.isdir(dd):
        mapas = len([f for f in os.listdir(dd) if re.match(r"Map\d+\.json$", f, re.I)])
    lista, ok = carregar_plugins(www)
    nplug = len([x for x in lista if x.get("status")]) if ok else 0
    mb = tam / 1048576.0
    if imgs > 3000 or mapas > 150 or mb > 600 or nplug > 80:
        perfil = "PESADO"
    elif imgs < 400 and mapas <= 12 and mb < 80 and nplug < 40:
        perfil = "LEVE"
    else:
        perfil = "MEDIO"
    print("Imagens: %d (%.0f MiB) | mapas: %d | plugins ativos: %d" % (imgs, mb, mapas, nplug))
    print(perfil)


# ------------------------------------------------ 9. aprender com o log do jogo
def _blocklist_extra():
    p = os.environ.get("PORTLANS_BLOCKLIST", "")
    if not p or not os.path.isfile(p):
        return {}
    try:
        obj = json.loads(ler_texto(p))
        return obj if isinstance(obj, dict) else {}
    except Exception:
        return {}


def _achar_port(destino, jogo):
    """Resolve o www sem selecionar portas por coincidencia parcial de nome."""
    def www_de(d):
        if not d or not os.path.isdir(d): return None
        for base in (d, os.path.join(d, "www")):
            if os.path.isfile(os.path.join(base, "js", "plugins.js")): return base
        return None
    if destino:
        return www_de(os.path.abspath(os.path.expanduser(destino.rstrip("/"))))
    base = os.environ.get("BASE_PORTS", "")
    norm = lambda x: re.sub(r"[^a-z0-9]", "", x.lower())
    alvo = norm(jogo)
    if not base or not os.path.isdir(base) or not alvo: return None
    achados = []
    for nome in sorted(os.listdir(base)):
        if norm(nome) == alvo:
            w = www_de(os.path.join(base, nome))
            if w: achados.append(w)
    return achados[0] if len(achados) == 1 else None


def _desativar_no_plugins_js(www, nomes, permitir_internos=False):
    """Desativa apenas entradas unicas/ativas; backup versionado e escrita atomica."""
    import tempfile
    pjs = os.path.join(www, "js", "plugins.js")
    if not os.path.isfile(pjs): return []
    raw, enc = ler_texto_enc(pjs)
    if "\ufffd" in raw:
        print("AVISO: plugins.js contem bytes nao decodificados; arquivo preservado.")
        return []
    loc = localizar_plugins(raw)
    if not loc: return []
    ini, fim = loc
    trecho = raw[ini+1:fim]
    feitos = []
    for nome in sorted(set(nomes)):
        if nome.lower().startswith("nm_port") and not permitir_internos:
            print("AVISO: plugin interno %s protegido; nao sera desativado." % nome)
            continue
        matches = []
        # Recalcula offsets a cada nome: true->false altera o comprimento do trecho.
        for a,b in _objetos_plugins_array(trecho):
            try: obj = json.loads(_limpar_json(trecho[a:b]))
            except Exception: continue
            if isinstance(obj, dict) and obj.get("name") == nome:
                matches.append((a,b,obj))
        if len(matches) != 1:
            if len(matches) > 1: print("AVISO: plugin %s duplicado; nao alterado." % nome)
            continue
        a,b,obj = matches[0]
        if obj.get("status") is not True: continue
        seg = trecho[a:b]
        novo_seg, n = re.subn(r'([\"\']status[\"\']\s*:\s*)true\b', r'\1false', seg, count=1)
        if n == 1:
            trecho = trecho[:a] + novo_seg + trecho[b:]
            feitos.append(nome)
    if feitos:
        import datetime
        stamp = datetime.datetime.now().strftime("%Y%m%d_%H%M%S")
        basebak = pjs + ".bak_" + stamp
        bak = basebak; i = 1
        while os.path.exists(bak): bak = "%s_%02d" % (basebak, i); i += 1
        with open(bak, "wb") as f: f.write(raw.encode(enc))
        novo = raw[:ini+1] + trecho + raw[fim:]
        fd, tmp = tempfile.mkstemp(prefix=".plugins_", suffix=".tmp", dir=os.path.dirname(pjs))
        try:
            with os.fdopen(fd, "wb") as f:
                f.write(novo.encode(enc)); f.flush(); os.fsync(f.fileno())
            os.replace(tmp, pjs)
        finally:
            if os.path.exists(tmp): os.remove(tmp)
        print("Backup criado: %s" % bak)
    return feitos


def _exportar_correcao(www, log_path, jogo, aplicados, corrigidas, desativar, cand, quarent, tem_guardian):
    """Monta a pasta 6: <jogo>/ com www/ corrigido (para copiar no aparelho), relatorio e log."""
    import datetime
    raiz = os.environ.get("PORTLANS_PASTA_PRONTAS", "")
    if not raiz:
        return None
    base_www = www.rstrip("/")
    pdir = os.path.basename(os.path.dirname(base_www)) if os.path.basename(base_www) == "www" else os.path.basename(base_www)
    nome = re.sub(r'[\\/:*?"<>|]+', "_", pdir or jogo or "jogo").strip() or "jogo"
    dest = os.path.join(raiz, nome)
    stamp = datetime.datetime.now().strftime("%Y%m%d_%H%M%S")
    try:
        if os.path.isdir(dest):
            itens = [x for x in os.listdir(dest) if x != "_anteriores"]
            if itens:
                ant = os.path.join(dest, "_anteriores", stamp)
                os.makedirs(ant, exist_ok=True)
                for x in itens:
                    shutil.move(os.path.join(dest, x), os.path.join(ant, x))
        os.makedirs(dest, exist_ok=True)
        arquivos = []
        if aplicados:
            d = os.path.join(dest, "www", "js")
            os.makedirs(d, exist_ok=True)
            shutil.copy2(os.path.join(www, "js", "plugins.js"), os.path.join(d, "plugins.js"))
            arquivos.append("www/js/plugins.js  (plugins com defeito desativados)")
        img_base = os.path.join(www, "img")
        n_img = 0
        for p in corrigidas:
            dst = os.path.join(dest, "www", "img", os.path.relpath(p, img_base))
            os.makedirs(os.path.dirname(dst), exist_ok=True)
            shutil.copy2(p, dst)
            n_img += 1
        if n_img:
            arquivos.append("www/img/...  (%d imagem(ns) trocada(s) por PNG de verdade)" % n_img)
        shutil.copy2(log_path, os.path.join(dest, "log_lido.txt"))
        linhas = ["RELATORIO DE CORRECAO - %s" % nome,
                  "Data: %s" % datetime.datetime.now().strftime("%d/%m/%Y %H:%M"),
                  "Log lido: %s" % os.path.basename(log_path),
                  "Guardian no log: %s" % ("sim" if tem_guardian else "nao (port feito com versao antiga do PortLans)"), "",
                  "O QUE FOI ENCONTRADO"]
        linhas.append(" - Plugins que quebraram o jogo: %s" % (", ".join(desativar) if desativar else "nenhum"))
        if cand:
            linhas.append(" - Plugins com erro (so aviso, nada desativado): %s" % ", ".join(cand[:8]))
        if quarent:
            linhas.append(" - Ja contidos em tempo real pelo Guardian: %s" % ", ".join(sorted(quarent)))
        linhas += ["", "O QUE FOI FEITO"]
        linhas.append(" - Plugins desativados: %s" % (", ".join(aplicados) if aplicados else "nenhum"))
        linhas.append(" - Imagens corrigidas: %d" % n_img)
        linhas += ["", "ARQUIVOS PARA COPIAR NO APARELHO"] + ([" - " + a for a in arquivos] if arquivos else [" - nenhum (veja acima)"])
        with open(os.path.join(dest, "RELATORIO.txt"), "w", encoding="utf-8", newline="\n") as f:
            f.write("\n".join(linhas) + "\n")
        if arquivos:
            como = ["COMO APLICAR A CORRECAO NO APARELHO", "",
                    "1) No aparelho (cartao SD), abra a pasta do jogo: ports/%s/" % nome,
                    "2) Copie a pasta \"www\" que esta AQUI (dentro desta pasta) para dentro de ports/%s/ e aceite substituir os arquivos." % nome,
                    "3) Abra o jogo e teste.",
                    "4) Se ainda travar: copie o novo log.txt da pasta do jogo para a pasta 5 e digite no Termux: correcao", "",
                    "Voce NAO precisa copiar RELATORIO.txt nem log_lido.txt."]
        else:
            como = ["NENHUM ARQUIVO PARA COPIAR", "",
                    "O log nao trouxe um defeito que o PortLans possa corrigir sozinho. Leia o RELATORIO.txt.",
                    "Se o jogo continua travando, mande o log completo para analise."]
        with open(os.path.join(dest, "COMO_APLICAR.txt"), "w", encoding="utf-8", newline="\n") as f:
            f.write("\n".join(como) + "\n")
        print("Correcao pronta para voce copiar: %s" % dest)
        return dest
    except OSError as e:
        print("AVISO: nao consegui montar a pasta de correcao pronta (%s)." % e)
        return None


def garantir_spine_embutido(www):
    """Embebe pixi-spine.js dentro de pixi.js e marca o carregamento no log.

    O pmjs executa os scripts declarados de origem, mas ignorou pixi-spine.js
    mesmo depois de declarado no index.html (o plugin continuou injetando o
    <script> dinamico, que fica _started=false). pixi.js SEMPRE e executado,
    entao a lib passa a rodar como parte dele. Um guard anti-duplicata evita
    aplicar duas vezes caso o index.html antigo ainda esteja no aparelho.
    """
    import datetime
    lib = os.path.join(www, "js", "libs", "pixi-spine.js")
    pixi = os.path.join(www, "js", "libs", "pixi.js")
    plugin = os.path.join(www, "js", "plugins", "PictureSpine.js")
    if not (os.path.isfile(lib) and os.path.isfile(pixi)):
        return []
    stamp = datetime.datetime.now().strftime("%Y%m%d_%H%M%S")
    feitos = []

    def backup(caminho):
        bak = "%s.bak_%s" % (caminho, stamp)
        n = 1
        while os.path.exists(bak):
            bak = "%s.bak_%s_%02d" % (caminho, stamp, n)
            n += 1
        shutil.copy2(caminho, bak)
        return bak

    # 1) Guard anti-duplicata + diagnostico dentro da propria lib.
    try:
        texto_lib, enc_lib = ler_texto_enc(lib)
    except Exception:
        return []
    if "NM_PortLansSpine" not in texto_lib:
        backup(lib)
        novo_lib = ("/* NM_PortLansSpine: executa uma unica vez. */\n"
                    "if (!PIXI.spine) {\n" + texto_lib +
                    "\n}\nconsole.log('[NM_PortLansSpine] lib pronta: PIXI.spine=' + "
                    "(typeof PIXI.spine));\n")
        with open(lib, "wb") as f:
            f.write(novo_lib.encode(enc_lib))
        feitos.append("pixi-spine.js: guard anti-duplicata + log de diagnostico")

    # 2) Embebe a lib no pixi.js (script que o runtime SEMPRE executa).
    try:
        raw_pixi, enc_pixi = ler_texto_enc(pixi)
    except Exception:
        return feitos
    if "PIXI.spine = pixi_spine" not in raw_pixi:
        bloco = ler_texto_enc(lib)[0]
        nl = "\r\n" if "\r\n" in raw_pixi else "\n"
        if nl != "\n":
            bloco = bloco.replace("\n", nl)
        backup(pixi)
        novo_pixi = (raw_pixi.rstrip("\r\n") + nl + nl +
                     "/* NM_PortLansSpine: pixi-spine embutido (script extra do "
                     "index.html ignorado pelo pmjs). */" + nl + bloco + nl)
        with open(pixi, "wb") as f:
            f.write(novo_pixi.encode(enc_pixi))
        feitos.append("pixi.js: pixi-spine embutido")

    # 3) Diagnostico no plugin: o proximo log diz se PIXI.spine existe.
    if os.path.isfile(plugin):
        try:
            txt_p, enc_p = ler_texto_enc(plugin)
        except Exception:
            txt_p = ""
        if txt_p and "[NM_PortLansSpine] PictureSpine" not in txt_p:
            marca = "'use strict';"
            pos = txt_p.find(marca)
            if pos >= 0:
                pos += len(marca)
                log_linha = ("\n    console.log('[NM_PortLansSpine] PictureSpine init: "
                             "PIXI.spine=' + (typeof PIXI.spine));")
                backup(plugin)
                with open(plugin, "wb") as f:
                    f.write((txt_p[:pos] + log_linha + txt_p[pos:]).encode(enc_p))
                feitos.append("PictureSpine.js: log de diagnostico")
    return feitos


def cmd_spine_embed(www):
    feitos = garantir_spine_embutido(www)
    if feitos:
        for linha in feitos:
            print("      [SPINE EMBED] %s" % linha)
    else:
        print("      [SPINE EMBED] pixi-spine ja embutido e diagnosticos presentes.")
    return feitos


def ativar_spine_lazy(www):
    """Carrega os skeletons Spine soba demanda em vez de todos no boot.

    O PictureSpine com 'disable auto loading=false' baixa os 13 JSON e cria
    texturas para todos os atlases de uma vez (~113 MP de pixels neste jogo).
    No RG35XX-Plus isso aparece no log como paradas de 4 a 16s fora do JS,
    imageRequests alto e fps proximo de 1. Com lazy=true os dados entram
    apenas quando um Sprite_Spine pede setSkeleton().
    """
    import datetime, re
    p = os.path.join(www, "js", "plugins.js")
    if not os.path.isfile(p):
        return []
    try:
        raw, enc = ler_texto_enc(p)
    except Exception:
        return []
    m = re.search(r'^[^\n]*"name"\s*:\s*"PictureSpine"[^\n]*$', raw, re.M)
    if not m or not re.search(r'"disable auto loading"\s*:\s*"false"', m.group(0)):
        return []
    novo_seg, n = re.subn(
        r'("disable auto loading"\s*:\s*)"false"', r'\1"true"', m.group(0), count=1)
    if not n:
        return []
    stamp = datetime.datetime.now().strftime("%Y%m%d_%H%M%S")
    bak = "%s.bak_%s" % (p, stamp)
    i = 1
    while os.path.exists(bak):
        bak = "%s.bak_%s_%02d" % (p, stamp, i)
        i += 1
    shutil.copy2(p, bak)
    novo = raw[:m.start()] + novo_seg + raw[m.end():]
    with open(p, "wb") as f:
        f.write(novo.encode(enc))
    return ["plugins.js: PictureSpine disable auto loading=true (lazy)"]


def cmd_spine_lazy(www):
    feitos = ativar_spine_lazy(www)
    if feitos:
        for linha in feitos:
            print("      [SPINE LAZY] %s" % linha)
    else:
        print("      [SPINE LAZY] PictureSpine ja carrega soba demanda (ou ausente).")
    return feitos


def otimizar_spine_update(www):
    """Evita recriar o mesmo Spine e atualizar pictures apagadas (log 8).

    O MV mantem 100 Sprite_Picture/100 Sprite_Spine. O PictureSpine atualizava
    todos por frame e, como Game_Spine.setSkeleton() acrescenta Date.now() ao
    nome, reexibir a mesma picture reconstruia o PIXI.spine.Spine e disparava
    restoreAnimation() com laco de catch-up (max=794ms em CGI/Sprite_Picture).
    """
    import datetime
    p = os.path.join(www, "js", "plugins", "PictureSpine.js")
    if not os.path.isfile(p):
        return []
    try:
        raw, enc = ler_texto_enc(p)
    except Exception:
        return []
    antigo_update = """        update() {
            let spine = this.spine();
            this.updateSkeleton(spine);
"""
    novo_update = """        update() {
            // CORRECAO PortLans: nao gasta CPU com picture apagada.
            if (this.parent && !this.parent.visible) return;
            let spine = this.spine();
            this.updateSkeleton(spine);
"""
    antigo_skel = """        updateSkeleton(spine) {
            if (spine) {
                if (spine.skeleton != this._skeleton) {
                    this.init();
                    let skeleton = spine.skeleton.replace(/_\\d+$/, '');
"""
    novo_skel = """        updateSkeleton(spine) {
            if (spine) {
                // CORRECAO PortLans: mesmo modelo (so o sufixo de tempo mudou)
                // reaproveita o Spine existente em vez de reconstrui-lo.
                let baseAtual  = String(spine.skeleton || '').replace(/_\\d+$/, '');
                let baseAntigo = String(this._skeleton || '').replace(/_\\d+$/, '');
                if (baseAtual && baseAntigo && baseAtual === baseAntigo && this._data) {
                    this._skeleton  = spine.skeleton;
                    this._track     = {};
                    this._skin      = [];
                    this._mix       = {};
                    this._color     = {};
                    this._mosaic    = {};
                    this._isRestore = false;
                    try {
                        this._data.state.clearTracks();
                        this._data.skeleton.setToSetupPose();
                    } catch (e) {}
                } else if (spine.skeleton != this._skeleton) {
                    this.init();
                    let skeleton = spine.skeleton.replace(/_\\d+$/, '');
"""
    import datetime as _dt
    stamp = _dt.datetime.now().strftime("%Y%m%d_%H%M%S")

    # SU_ExpandedPictureSpine substitui updateSkeleton DEPOIS do PictureSpine.
    # Sem patched-lo tambem, o reaproveitamento nunca vale nesses jogos:
    # Container/SpineMesh crescem sem limite (log projeto de teste MV 3).
    antigo_su = """    Sprite_Spine.prototype.updateSkeleton = function (spine) {
        if (spine) {
            if (spine.skeleton != this._skeleton) {
                this.init();
                let skeleton = spine.skeleton.replace(/_\\d+$/, "");
"""
    novo_su = """    Sprite_Spine.prototype.updateSkeleton = function (spine) {
        if (spine) {
            // CORRECAO PortLans: mesmo modelo (so o sufixo de tempo mudou)
            // reaproveita o Spine existente em vez de reconstrui-lo.
            let baseAtual  = String(spine.skeleton || '').replace(/_\\d+$/, '');
            let baseAntigo = String(this._skeleton || '').replace(/_\\d+$/, '');
            if (baseAtual && baseAntigo && baseAtual === baseAntigo && this._data) {
                this._skeleton  = spine.skeleton;
                this._track     = {};
                this._skin      = [];
                this._mix       = {};
                this._color     = {};
                this._mosaic    = {};
                this._isRestore = false;
                try {
                    this._data.state.clearTracks();
                    this._data.skeleton.setToSetupPose();
                } catch (e) {}
            } else if (spine.skeleton != this._skeleton) {
                this.init();
                let skeleton = spine.skeleton.replace(/_\\d+$/, "");
"""
    feitos = []
    novo = raw
    if antigo_update in novo:
        novo = novo.replace(antigo_update, novo_update, 1)
        feitos.append("PictureSpine.js: update ignora pictures invisiveis")
    if antigo_skel in novo:
        novo = novo.replace(antigo_skel, novo_skel, 1)
        feitos.append("PictureSpine.js: reaproveita Spine do mesmo modelo")
    su = os.path.join(www, "js", "plugins", "SU_ExpandedPictureSpine.js")
    if not feitos and not os.path.isfile(su):
        return []
    if os.path.isfile(su):
        try:
            su_raw, su_enc = ler_texto_enc(su)
            su_novo = su_raw
            if antigo_su in su_raw:
                su_novo = su_raw.replace(antigo_su, novo_su, 1)
        except Exception:
            su_novo = None
        if su_novo != su_raw:
            su_bak = "%s.bak_%s" % (su, stamp)
            shutil.copy2(su, su_bak)
            with open(su, "wb") as f:
                f.write(su_novo.encode(su_enc))
            feitos.append("SU_ExpandedPictureSpine.js: reaproveita Spine do mesmo modelo")
    bak = "%s.bak_%s" % (p, stamp)
    i = 1
    while os.path.exists(bak):
        bak = "%s.bak_%s_%02d" % (p, stamp, i)
        i += 1
    shutil.copy2(p, bak)
    with open(p, "wb") as f:
        f.write(novo.encode(enc))
    return feitos


def cmd_spine_tune(www):
    feitos = otimizar_spine_update(www)
    if feitos:
        for linha in feitos:
            print("      [SPINE TUNE] %s" % linha)
    else:
        print("      [SPINE TUNE] PictureSpine ja otimizado (ou padrao diferente).")
    return feitos


def otimizar_picture_vazia(www):
    """Pula update de Sprite_Picture vazio (log projeto de teste MV 4).

    O MV cria 100 Sprite_Picture e chama update em todos por frame, mesmo com
    ~90 sem picture. Cada update custa ~0.2ms; 33.000 chamadas em 15s comem
    mais da metade da CPU do jogo. O proxy so pula depois que o sprite ja foi
    limpo uma vez (um update completo roda apos a remocao para nao deixar
    Spine fantasma). Nao altera imagem, camera, toque nem resolucao.
    """
    p = os.path.join(www, "js", "plugins", "NM_PortOptimizer.js")
    if not os.path.isfile(p):
        return []
    try:
        raw, enc = ler_texto_enc(p)
    except Exception:
        return []
    if "__nmSkipEmpty" in raw:
        return []
    idx = raw.rfind("})();")
    if idx < 0:
        return []
    bloco = '''
  // CORRECAO PortLans (log projeto de teste MV 4): o MV cria 100 Sprite_Picture e
  // atualiza todos por frame, mesmo com ~90 vazios. Pula o update quando
  // nao ha picture e o sprite ja foi limpo (um update completo ainda roda
  // apos a remocao, para nao deixar Spine fantasma). Visual inalterado.
  try {
    if (typeof Sprite_Picture !== 'undefined' && Sprite_Picture.prototype &&
        !Sprite_Picture.prototype.__nmSkipEmpty) {
      var _nmPicUpdate = Sprite_Picture.prototype.update;
      Sprite_Picture.prototype.update = function () {
        var pic = null;
        try { pic = this.picture(); } catch (e) { return _nmPicUpdate.apply(this, arguments); }
        if (pic) {
          this.__nmEmptyClean = false;
        } else if (this.__nmEmptyClean && !this.bitmap && !this.visible) {
          return;
        }
        var r = _nmPicUpdate.apply(this, arguments);
        if (!pic) this.__nmEmptyClean = true;
        return r;
      };
      Sprite_Picture.prototype.__nmSkipEmpty = true;
    }
  } catch (e) { }
'''
    novo = raw[:idx] + bloco + raw[idx:]
    import datetime as _dt
    stamp = _dt.datetime.now().strftime("%Y%m%d_%H%M%S")
    bak = "%s.bak_%s" % (p, stamp)
    i = 1
    while os.path.exists(bak):
        bak = "%s.bak_%s_%02d" % (p, stamp, i)
        i += 1
    shutil.copy2(p, bak)
    with open(p, "wb") as f:
        f.write(novo.encode(enc))
    return ["NM_PortOptimizer.js: update de picture vazia ignorado"]


def cmd_picture_tune(www):
    feitos = otimizar_picture_vazia(www)
    if feitos:
        for linha in feitos:
            print("      [PICTURE TUNE] %s" % linha)
    else:
        print("      [PICTURE TUNE] picture vazia ja otimizado (ou plugin ausente).")
    return feitos


def garantir_pixi_spine_index(www):
    """Inclui pixi-spine.js no index.html, antes dos plugins.

    O PictureSpine so injeta o <script> via DOM quando PIXI.spine nao existe.
    No pmjs esse script dinamico fica com _started=false e nunca roda: o registro
    de skeletons continua vazio e NENHUM sprite Spine aparece, sem gerar erro.
    Um script declarado no index.html, pelo contrario, e executado pelo runtime.
    """
    import datetime
    indice = os.path.join(www, "index.html")
    lib = os.path.join(www, "js", "libs", "pixi-spine.js")
    if not os.path.isfile(indice) or not os.path.isfile(lib):
        return False
    try:
        raw, enc = ler_texto_enc(indice)
    except Exception:
        return False
    if re.search(r'<script[^>]+src=["\'][^"\']*pixi-spine\.js["\']', raw, re.I):
        return False
    tag = '<script type="text/javascript" src="js/libs/pixi-spine.js"></script>'
    nl = "\r\n" if "\r\n" in raw else "\n"
    m = re.search(r'([ \t]*)<script[^>]+src=["\'][^"\']*pixi\.js["\'][^>]*>\s*</script>[ \t]*\r?\n',
                  raw, re.I)
    if m:
        recuo = m.group(1)
        pos = m.end(0)
        novo = raw[:pos] + recuo + tag + nl + raw[pos:]
    else:
        m = re.search(r'([ \t]*)</body>', raw, re.I)
        if not m:
            return False
        pos = m.start(0)
        novo = raw[:pos] + tag + nl + raw[pos:]
    if novo == raw:
        return False
    stamp = datetime.datetime.now().strftime("%Y%m%d_%H%M%S")
    bak = "%s.bak_%s" % (indice, stamp)
    n = 1
    while os.path.exists(bak):
        bak = "%s.bak_%s_%02d" % (indice, stamp, n)
        n += 1
    with open(bak, "wb") as f:
        f.write(raw.encode(enc))
    with open(indice, "wb") as f:
        f.write(novo.encode(enc))
    return True


def cmd_spine_index(www):
    if garantir_pixi_spine_index(www):
        print("      [SPINE INDEX] pixi-spine.js incluido no index.html antes dos plugins.")
        return ["index.html: pixi-spine.js incluido"]
    print("      [SPINE INDEX] pixi-spine.js ja estava no index.html (ou lib ausente).")
    return []


def dividir_atlas_spine_grande(www, max_lado=8192):
    """Reembala paginas de atlas Spine maiores que o limite de textura da GPU.

    O preparador do pmjs ate divide imagens grandes em chunks, mas um atlas
    Spine precisa de TODAS as regioes em uma unica textura (os UVs sao relativos
    a pagina). Quando a pagina tem 15115px e a GPU aceita no maximo 8192, as
    regioes além do limite simplesmente nao pintam. Aqui a pagina e repackada
    em paginas menores, mantendo nome das regioes, orig/offset e os pixels.
    """
    import datetime
    try:
        max_side = max(1024, int(max_lado))
    except Exception:
        max_side = 8192
    if not HAS_PIL or Image is None:
        print("      AVISO: PIL indisponivel; atlas Spine nao verificado.")
        return []
    d = os.path.join(www, "img", "spines")
    if not os.path.isdir(d):
        return []
    stamp = datetime.datetime.now().strftime("%Y%m%d_%H%M%S")
    feitos = []
    re_size = re.compile(r"^size\s*:\s*(\d+)\s*,\s*(\d+)\s*$", re.I)

    def parse_atlas(texto):
        linhas = texto.splitlines()
        # So 'size:' na coluna 0 abre pagina; as regioes tem '  size:' indentado.
        inicios = [i - 1 for i, l in enumerate(linhas)
                   if i > 0 and l and not l[0].isspace() and re_size.match(l.strip())]
        paginas = []
        for pos, s in enumerate(inicios):
            cabecalho = []
            i = s + 1
            while (i < len(linhas) and not linhas[i].startswith((" ", "\t")) and
                   re.match(r"^[A-Za-z_]+\s*:", linhas[i])):
                cabecalho.append(linhas[i])
                i += 1
            regioes = []
            fim = inicios[pos + 1] if pos + 1 < len(inicios) else len(linhas)
            while i < fim:
                if not linhas[i].strip() or linhas[i].startswith((" ", "\t")):
                    i += 1
                    continue
                nome = linhas[i]
                i += 1
                props = []
                while i < fim and (linhas[i].startswith((" ", "\t")) or not linhas[i].strip()):
                    if linhas[i].strip():
                        props.append(linhas[i])
                    i += 1
                regioes.append((nome, props))
            m = re_size.match(cabecalho[0].strip()) if cabecalho else None
            paginas.append({
                "nome": linhas[s].strip(), "cabecalho": cabecalho, "regioes": regioes,
                "w": int(m.group(1)) if m else 0, "h": int(m.group(2)) if m else 0,
            })
        return paginas

    def serializar(paginas):
        out = []
        for p in paginas:
            out.append(p["nome"])
            out.extend(p["cabecalho"])
            for nome, props in p["regioes"]:
                out.append(nome)
                out.extend(props)
            out.append("")
        return "\n".join(out).rstrip() + "\n"

    def tupla(props, chave):
        for linha in props:
            m = re.match(r"^\s*" + chave + r"\s*:\s*(\d+)\s*,\s*(\d+)", linha, re.I)
            if m:
                return int(m.group(1)), int(m.group(2))
        return None

    def valor(props, chave):
        for linha in props:
            m = re.match(r"^\s*([A-Za-z_]+)\s*:\s*(.*)$", linha)
            if m and m.group(1).lower() == chave.lower():
                return m.group(2).strip()
        return ""

    for arquivo in sorted(os.listdir(d)):
        if not arquivo.lower().endswith(".atlas"):
            continue
        atlas = os.path.join(d, arquivo)
        try:
            texto, enc = ler_texto_enc(atlas)
        except Exception:
            continue
        paginas = parse_atlas(texto)
        if not paginas:
            continue
        novas = []
        mudou = False
        for page in paginas:
            if page["w"] <= max_side and page["h"] <= max_side:
                novas.append(page)
                continue
            img_path = os.path.join(d, page["nome"])
            if not os.path.isfile(img_path):
                print("      AVISO: %s sem PNG; atlas preservado." % page["nome"])
                novas.append(page)
                continue
            try:
                img = Image.open(img_path).convert("RGBA")
            except Exception:
                novas.append(page)
                continue
            itens = []
            seguro = True
            for nome_reg, props in page["regioes"]:
                xy, sz = tupla(props, "xy"), tupla(props, "size")
                if not xy or not sz or valor(props, "rotate").lower() not in ("false", "0", ""):
                    seguro = False
                    break
                if sz[0] > max_side or sz[1] > max_side:
                    seguro = False
                    break
                itens.append({"nome": nome_reg, "props": props,
                              "x": xy[0], "y": xy[1], "w": sz[0], "h": sz[1]})
            if not seguro or not itens:
                print("      AVISO: %s tem regiao rotacionada ou grande demais; preservado." % page["nome"])
                novas.append(page)
                continue

            # Backup do atlas e da pagina original antes de tocar em qualquer coisa.
            for alvo in (atlas, img_path):
                bak = "%s.bak_%s" % (alvo, stamp)
                n = 1
                while os.path.exists(bak):
                    bak = "%s.bak_%s_%02d" % (alvo, stamp, n)
                    n += 1
                shutil.copy2(alvo, bak)

            prateleiras = []
            for it in sorted(itens, key=lambda z: -z["w"]):
                escolhida = None
                for sh in prateleiras:
                    nx = sh["w"] + 2 if sh["itens"] else 1
                    if nx + it["w"] - 1 <= max_side and it["h"] <= max_side:
                        escolhida = (sh, nx, 1)
                        break
                if escolhida is None:
                    sh = {"itens": [], "w": 0, "h": 0}
                    prateleiras.append(sh)
                    escolhida = (sh, 1, 1)
                sh, nx, ny = escolhida
                it["nx"], it["ny"] = nx, ny
                sh["itens"].append(it)
                sh["w"] = max(sh["w"], nx + it["w"] - 1)
                sh["h"] = max(sh["h"], ny + it["h"] - 1)

            base, ext = os.path.splitext(page["nome"])
            ext = ext or ".png"
            geradas = []
            for indice, sh in enumerate(prateleiras, 1):
                pw = min(max_side, sh["w"] + 2)
                ph = min(max_side, sh["h"] + 2)
                canvas = Image.new("RGBA", (pw, ph), (0, 0, 0, 0))
                regs = []
                for it in sh["itens"]:
                    fatia = img.crop((it["x"], it["y"], it["x"] + it["w"], it["y"] + it["h"]))
                    canvas.paste(fatia, (it["nx"], it["ny"]))
                    # Prova de integridade: o pixel tem que ser EXATAMENTE o mesmo.
                    if canvas.crop((it["nx"], it["ny"], it["nx"] + it["w"],
                                    it["ny"] + it["h"])).tobytes() != fatia.tobytes():
                        raise RuntimeError("falha ao copiar regiao %s do atlas %s" %
                                           (it["nome"], arquivo))
                    props = ["  xy: %d, %d" % (it["nx"], it["ny"])
                             if re.match(r"^\s*xy\s*:", l, re.I) else l
                             for l in it["props"]]
                    regs.append((it["nome"], props))
                nome_pagina = page["nome"] if indice == 1 else "%s_p%d%s" % (base, indice, ext)
                cab = ["size: %d,%d" % (pw, ph)] + [h for h in page["cabecalho"]
                                                   if not re_size.match(h.strip())]
                geradas.append((nome_pagina, canvas, cab, regs, pw, ph))
            for nome_pagina, canvas, cab, regs, pw, ph in geradas:
                canvas.save(os.path.join(d, nome_pagina))
                novas.append({"nome": nome_pagina, "cabecalho": cab, "regioes": regs,
                              "w": pw, "h": ph})
            mudou = True
            feitos.append("%s: %dx%d -> %d paginas (max %d)" %
                          (arquivo, page["w"], page["h"], len(geradas), max_side))
        if mudou:
            with open(atlas, "wb") as f:
                f.write(serializar(novas).encode(enc))
    return feitos


def cmd_atlas_spine(www, max_lado="8192"):
    feitos = dividir_atlas_spine_grande(www, max_lado)
    if feitos:
        for linha in feitos:
            print("      [ATLAS SPLIT] %s" % linha)
    else:
        print("      [ATLAS SPLIT] nenhuma pagina de atlas excede %s px." % max_lado)
    return feitos


def corrigir_spine_unknown_model(www):
    """Impede que um modelo Spine ausente desative todos os sprites do jogo.

    O PictureSpine lanca 'unknown model' quando um skeleton ainda nao foi
    registrado. O Guardian isola Sprite_Spine.updateSkeleton e, apos 3 falhas,
    troca o metodo por no-op: cenario e personagens (todos Spine) ficam pretos.
    """
    import datetime
    pdir = os.path.join(www, "js", "plugins")
    stamp = datetime.datetime.now().strftime("%Y%m%d_%H%M%S")
    feitos = []

    def trocar(arquivo, antigo, novo, esperado=1):
        p = os.path.join(pdir, arquivo)
        if not os.path.isfile(p):
            return
        try:
            raw, enc = ler_texto_enc(p)
        except Exception:
            return
        if novo in raw or raw.count(antigo) != esperado:
            return
        bak = "%s.bak_%s" % (p, stamp)
        i = 1
        while os.path.exists(bak):
            bak = "%s.bak_%s_%02d" % (p, stamp, i)
            i += 1
        with open(bak, "wb") as f:
            f.write(raw.encode(enc))
        with open(p, "wb") as f:
            f.write(raw.replace(antigo, novo).encode(enc))
        feitos.append(arquivo)

    throw_old = "throw Error(`'${skeleton}' is unknown model.`);"
    throw_new = ("Game_Spine.loadSkeleton(skeleton); // CORRECAO PortLans: "
                 "modelo ausente nao derruba os demais sprites Spine")
    for nome in ("PictureSpine.js", "SU_ExpandedPictureSpine.js"):
        trocar(nome, throw_old, throw_new)

    guard_old = (
        "      var orig = C.prototype[meth], fails = 0, pname = pluginFromStack(file);\n"
        "      C.prototype[meth] = function () {\n"
        "        try { return orig.apply(this, arguments); }\n"
        "        catch (err) {\n"
        "          fails++;\n"
        "          if (fails >= QN) {\n"
    )
    guard_new = (
        "      var orig = C.prototype[meth], fails = 0, pname = pluginFromStack(file);\n"
        "      // Nunca desativa metodo compartilhado de renderizacao Spine.\n"
        "      var semQuarentena = /^Sprite_Spine\\.(updateSkeleton|update)$/.test(key);\n"
        "      C.prototype[meth] = function () {\n"
        "        try { return orig.apply(this, arguments); }\n"
        "        catch (err) {\n"
        "          fails++;\n"
        "          if (fails >= QN && !semQuarentena) {\n"
    )
    trocar("NM_PortGuardian.js", guard_old, guard_new)
    return feitos


def registrar_correcao_documento(jogo, log_path, aplicados, corrigidas, quarent, spine=(), atlas=()):
    """Anota cada correcao aplicada na pasta amarela (documento cumulativo)."""
    import datetime
    base = os.environ.get("PORTLANS_DIR", "")
    if not base:
        bp = os.environ.get("BASE_PORTS", "")
        if bp:
            base = os.path.dirname(bp)
    if not base:
        base = "/storage/emulated/0/PortLans"
    dest = os.path.join(base, "0 - 🟨 Correcoes de IA (documentacao)")
    try:
        os.makedirs(dest, exist_ok=True)
    except OSError:
        return
    doc = os.path.join(dest, "DOCUMENTO-CORRECOES.txt")
    try:
        antigo = ler_texto(doc) if os.path.isfile(doc) else ""
    except Exception:
        antigo = ""
    chave = "Plugins desativados automaticamente: %s" % ", ".join(sorted(aplicados)) if aplicados else ""
    if chave and chave in antigo and os.path.basename(log_path) in antigo:
        return
    linhas = [
        "",
        "[%s] Jogo: %s" % (datetime.date.today().isoformat(), jogo or "(nao identificado)"),
        "-" * 80,
    ]
    if aplicados:
        linhas.append("Plugins desativados automaticamente: %s" % ", ".join(sorted(aplicados)))
        if "DevToolsManage" in aplicados:
            linhas.append("  DevToolsManage e apenas ferramenta de desenvolvedor; a opcao")
            linhas.append("  'info no boot' despejava document.head/body (~230 linhas) no log.")
    if corrigidas:
        linhas.append("Imagens saneadas: %s" % ", ".join(
            os.path.basename(str(x)) for x in corrigidas[:8]))
    if quarent:
        linhas.append("Contidos pelo Guardian (mantidos ativos): %s" % ", ".join(sorted(quarent)))
    if spine:
        modelo = sorted(s for s in spine if not s.startswith("index.html:"))
        indice = sorted(s for s in spine if s.startswith("index.html:"))
        if modelo:
            linhas.append("Correcao Spine (modelo ausente nao apaga os sprites): %s" %
                          ", ".join(modelo))
        if indice:
            linhas.append("Spine carregado no index.html (script dinamico nao roda no pmjs): %s" %
                          ", ".join(indice))
    if atlas:
        linhas.append("Atlas Spine divididos para caber na GPU: %s" %
                      "; ".join(sorted(atlas)))
    linhas.append("Log origem: %s" % os.path.basename(log_path))
    linhas.append("Resultado: APLICADO - aguardando confirmacao no aparelho.")
    try:
        with open(doc, "a", encoding="utf-8", newline="\n") as f:
            f.write("\n".join(linhas) + "\n")
        print("Documento de correcoes atualizado: %s" % doc)
    except OSError:
        pass


def cmd_aplicar_log(log_path, destino="", jobs="4"):
    import datetime
    from collections import Counter
    if not os.path.isfile(log_path):
        print("ERRO: log nao encontrado: %s" % log_path)
        sys.exit(1)
    txt = ler_texto(log_path)
    jm = re.search(r"/(?:userdata/roms|storage/roms|roms2?|mnt/[^/\n]+/roms)/ports/([^/\n]+?)/www/", txt)
    jogo = jm.group(1) if jm else ""
    if not jogo:
        base_log = os.path.splitext(os.path.basename(log_path))[0]
        base_log = re.sub(r"^\d{8}_\d{6}_", "", base_log).strip()
        if base_log.lower() not in ("log", "log_lido", "saida", "output", "erro", "error"):
            jogo = base_log
    meu = lambda n: n and not n.lower().startswith("nm_port")

    falhou = {m.group(1) for m in re.finditer(r"\[pmjs\]\s+(\S+) failed \(", txt)}
    # Stack traces sao pistas, nao prova causal suficiente para desativacao automatica.
    fatal = set()
    rastros = set()
    for m in re.finditer(r"event error:", txt, flags=re.I):
        p = re.search(r"/plugins/([^/\n:()]+?)\.js", txt[m.end():m.end() + 2500], flags=re.I)
        if p: rastros.add(p.group(1))
    problem = {m.group(1) for m in re.finditer(r"PLUGIN PROBLEMATICO: (\S+)", txt)}
    quarent = {m.group(1).strip() for m in re.finditer(r"QUARENTENA: \S+ \(plugin ([^)]+)\)", txt)}
    erros = Counter()
    grupo = []
    for ln in txt.splitlines() + [""]:
        if " ERROR " in ln:
            grupo.append(ln)
            continue
        if grupo:
            bloco = "\n".join(grupo)
            for g in grupo:
                p = re.search(r"/plugins/([^/\n:()]+?)\.js:\d+", g)
                if p:
                    erros[p.group(1)] += 1
                    break
            grupo = []
    png_ruins = len(re.findall(r"invalid preparation PNG", txt))
    tem_guardian = "[NM_PortGuardian] ATIVO" in txt
    saude = re.findall(r"\[NM_PortGuardian\] (SAUDE=[^\n]*)", txt)

    print("Jogo no log: %s" % (jogo or "(nao identificado)"))
    print("Guardian no log: %s" % ("sim" if tem_guardian else "NAO (port feito com versao antiga do PortLans; refaca o port)"))
    if saude:
        print("Ultima saude: %s" % saude[-1][:200])

    www = _achar_port(destino, jogo)
    if not jogo and www:
        jogo = os.path.basename(os.path.dirname(os.path.abspath(www)))
    if not www:
        print("AVISO: pasta do port nao encontrada. Passe-a como 2o argumento (a que tem www/js/plugins.js).")
    else:
        # Tambem instala a camada nova em ports existentes quando o usuario
        # aplica uma correcao por log; nao reescreve nem remove plugins originais.
        cmd_portcompat(www)

    # Apenas marcadores explicitos do carregador/Guardian autorizam desativacao.
    desativar = sorted({n for n in (falhou | problem) if meu(n)})

    # PMJS recusa overrides de metodos de renderizacao. Aqui a recusa e explicita
    # no log ("unsupported native capability" / "[pmjs-compat] render.render-method"),
    # entao podemos desativar o UNICO plugin que faz o override. Para encontrar o
    # culpado, seguimos a cadeia de prototypes do nucleo (ex.: Spriteset_Map herda
    # de Spriteset_Base, que herda de Sprite) e procuramos o metodo nos plugins.
    render_refs = sorted(set(re.findall(
        r"unsupported native capability:\s*render\.render-method:\s*([A-Za-z0-9_.$]+)",
        txt, flags=re.I)))
    render_refs += sorted(set(re.findall(
        r"\[pmjs-compat\]\s*render\.render-method:\s*([A-Za-z0-9_.$]+)", txt, flags=re.I)))
    render_refs = sorted(set(render_refs))

    plugins_ativos = set()
    if www:
        try:
            lista_pj, _ = carregar_plugins(www)
            plugins_ativos = {str(p.get("name", "")).lower() for p in lista_pj if p.get("status") is True}
        except Exception:
            pass

    codigos_render = {}
    if www:
        pdir_render = os.path.join(www, "js", "plugins")
        try:
            arquivos_render = [n for n in os.listdir(pdir_render)
                               if n.lower().endswith(".js") and not n.lower().startswith("nm_port")]
        except OSError:
            arquivos_render = []
        if plugins_ativos:
            arquivos_render = [n for n in arquivos_render
                               if os.path.splitext(n)[0].lower() in plugins_ativos]
        for arq in arquivos_render:
            try:
                codigos_render[arq] = ler_texto(os.path.join(pdir_render, arq))
            except Exception:
                pass

    if render_refs and www:
        pdir_js = os.path.join(www, "js")

        def cadeia_prototypes(classe, vistos=None):
            if vistos is None:
                vistos = set()
            if classe in vistos:
                return []
            vistos.add(classe)
            cadeia = [classe]
            pai_re = re.compile(
                r"\b" + re.escape(classe) + r"\.prototype\s*=\s*Object\.create\(\s*([A-Za-z_$][\w$]*)\.prototype")
            for arq in ("rpg_sprites.js", "rpg_core.js", "rmmz_sprites.js", "rmmz_core.js"):
                fp = os.path.join(pdir_js, arq)
                if not os.path.isfile(fp):
                    continue
                try:
                    codigo = ler_texto(fp)
                except Exception:
                    continue
                for m in pai_re.finditer(codigo):
                    cadeia.extend(cadeia_prototypes(m.group(1), vistos))
            return cadeia

        for ref in render_refs:
            partes = ref.split(".")
            classe = partes[0]
            metodo = partes[1] if len(partes) > 1 else "_renderWebGL"
            cadeia = cadeia_prototypes(classe)
            achados_render = []
            for arq, codigo in codigos_render.items():
                for cls in cadeia:
                    padroes = [
                        re.compile(r"\b" + re.escape(cls) + r"\s*\.\s*prototype\s*\.\s*" + re.escape(metodo) + r"\s*="),
                        re.compile(r"Object\.defineProperty\(\s*" + re.escape(cls) + r"\s*\.\s*prototype\s*,\s*['\"]" + re.escape(metodo) + r"['\"]"),
                    ]
                    if any(p.search(codigo) for p in padroes):
                        achados_render.append(os.path.splitext(arq)[0])
                        break
            if len(achados_render) == 1 and meu(achados_render[0]):
                autor = achados_render[0]
                if autor not in desativar:
                    desativar.append(autor)
                print("[DIAGNOSTICO RENDER] %s: PMJS recusou o metodo; unico override em %s -> desativando." % (ref, autor))
            elif achados_render:
                print("[DIAGNOSTICO RENDER] %s: varios candidatos (%s); nenhuma alteracao automatica." %
                      (ref, ", ".join(sorted(achados_render))))
            else:
                print("[DIAGNOSTICO RENDER] %s: nenhum override identificavel por busca estatica; precisa do plugin/port para analise." % ref)

    # Mascaras/filtros de sprite tambem nao sao codificados pelo renderizador
    # nativo do pmjs; o efeito visivel e uma imagem preta cobrindo o cenario.
    mascaras_recusadas = re.findall(
        r"\[pmjs-compat\]\s*render\.(?:mask|filter-program):[^\n]*", txt, flags=re.I)
    if mascaras_recusadas and www:
        padrao_mascara = re.compile(r"\.mask\s*=|setMask\s*\(|applyMask\s*\(|maskFilter")
        achados_mascara = [os.path.splitext(arq)[0] for arq, codigo in codigos_render.items()
                           if padrao_mascara.search(codigo)]
        if len(achados_mascara) == 1 and meu(achados_mascara[0]):
            autor = achados_mascara[0]
            if autor not in desativar:
                desativar.append(autor)
            print("[DIAGNOSTICO MASCARA] PMJS nao codificou a mascara/filtro; unico plugin que aplica mascara: %s -> desativando." % autor)
        elif achados_mascara:
            print("[DIAGNOSTICO MASCARA] varios candidatos (%s); nenhuma alteracao automatica." %
                  ", ".join(sorted(achados_mascara)))
        else:
            print("[DIAGNOSTICO MASCARA] mascara recusada, mas nenhum plugin identificado por busca estatica.")

    # DevToolsManage com "info no boot" despeja document.head/document.body
    # inteiros no log (~230 linhas) sem trazer informacao util. So um plugin
    # de desenvolvimento; desativa-lo deixa o proximo log bem menor.
    if (www and "devtoolsmanage" in plugins_ativos and
            re.search(r"\*\*\*\s+document head\s+\*\*\*", txt, re.I) and
            "DevToolsManage" not in desativar):
        desativar.append("DevToolsManage")
        print("[LIMPEZA LOG] DevToolsManage imprimiu document.head/body no boot -> desativado (plugin de dev).")

    desativar = sorted(set(desativar))
    cand = sorted({n for n in (set(erros) | rastros) if meu(n) and n not in desativar})

    if desativar:
        print("Plugins desativados (falha ou limpeza de log): %s" % ", ".join(desativar))
    else:
        print("Nenhum plugin com falha fatal no log.")
    if cand:
        print("Plugins com erros repetidos (so aviso, nao desativados): %s" % ", ".join(
            "%s(%dx)" % (n, erros[n]) for n in cand[:6]))

    if rastros:
        print("Plugins citados em stack trace (somente aviso; nao desativados): %s" % ", ".join(sorted(rastros)))
    if quarent:
        print("Ja contidos em tempo real pelo Guardian: %s" % ", ".join(sorted(quarent)))

    # Um skeleton Spine ausente faz o PictureSpine lancar 'unknown model'.
    # O Guardian entao transforma Sprite_Spine.updateSkeleton em no-op e todos
    # os sprites Spine (cenario/personagens) desaparecem. Corrige na origem.
    feitos_spine = []
    spine_bad = (re.search(r"'[^']+' is unknown model", txt, re.I) and
                 re.search(r"QUARENTENA:\s*Sprite_Spine\.(updateSkeleton|update)", txt, re.I))
    if spine_bad and www:
        feitos_spine = corrigir_spine_unknown_model(www)
        if feitos_spine:
            print("[CORRECAO SPINE] modelo ausente nao desativa mais os sprites: %s" %
                  ", ".join(feitos_spine))
        else:
            print("[CORRECAO SPINE] padrao visto no log, mas nenhum arquivo precisou de patch.")

    # Script dinamico do PictureSpine fica _started=false no pmjs: o index.html
    # precisa declarar pixi-spine.js para PIXI.spine existir antes dos plugins.
    spine_js_parado = bool(re.search(
        r"pixi-spine\.js[\s\S]{0,300}?_started:\s*false", txt, re.I))
    if www and (spine_js_parado or spine_bad):
        if garantir_pixi_spine_index(www):
            feitos_spine.append("index.html: pixi-spine.js incluido")
            print("[CORRECAO SPINE] pixi-spine.js declarado no index.html.")
        embutidos = garantir_spine_embutido(www)
        if embutidos:
            feitos_spine.extend(embutidos)
            print("[CORRECAO SPINE] lib embutida no pixi.js: %s" % "; ".join(embutidos))

    # Com a lib carregada, carregar os 13 atlases no boot enche a RAM e trava o
    # mapa. Os sinais sao paradas longas fora do JS + fps muito baixo.
    sinais_lazy = []
    if www and re.search(r"PictureSpine init: PIXI\.spine=object", txt, re.I):
        m_fps = re.search(r"fpsAprox[=\s]+([\d.]+)", txt, re.I)
        if m_fps and float(m_fps.group(1)) < 10:
            sinais_lazy.append("fpsAprox=%s" % m_fps.group(1))
        for m in re.finditer(r"PARADA de (\d+) ms", txt, re.I):
            if int(m.group(1)) >= 5000:
                sinais_lazy.append("parada de %s ms" % m.group(1))
                break
        m_img = re.search(r"imageRequests=(\d+)", txt, re.I)
        if m_img and int(m_img.group(1)) >= 50:
            sinais_lazy.append("imageRequests=%s" % m_img.group(1))
    if www and sinais_lazy:
        laz = ativar_spine_lazy(www)
        if laz:
            feitos_spine.extend(laz)
            print("[CORRECAO SPINE] skeletons passam a carregar soba demanda (%s): %s" %
                  ("; ".join(sinais_lazy[:3]), "; ".join(laz)))

    # 100 Sprite_Spine atualizando por frame + picos de ~800ms no update de uma
    # picture: evita trabalho em picture apagada e reaproveita o mesmo modelo.
    sinais_tune = []
    if www and re.search(r"Sprite_Picture\s*:\s*100", txt, re.I):
        sinais_tune.append("100 Sprite_Picture/Sprite_Spine")
        m_anim = re.search(r'"animation"\s*:\s*(\d+)', txt)
        if m_anim and int(m_anim.group(1)) >= 10000:
            sinais_tune.append("animation=%s" % m_anim.group(1))
        m_max = re.search(r"CGI/Sprite_Picture[^\n]*max=(\d+(?:\.\d+)?)ms", txt, re.I)
        if m_max and float(m_max.group(1)) >= 200:
            sinais_tune.append("CGI/Sprite_Picture max=%sms" % m_max.group(1))
        if len(sinais_tune) > 1:
            tune = otimizar_spine_update(www)
            if tune:
                feitos_spine.extend(tune)
                print("[CORRECAO SPINE] update de Spine otimizado (%s): %s" %
                      ("; ".join(sinais_tune), "; ".join(tune)))
            pic = otimizar_picture_vazia(www)
            if pic:
                feitos_spine.extend(pic)
                print("[CORRECAO PICTURE] %s (%s)" %
                      ("; ".join(pic), "; ".join(sinais_tune[:3])))

    # Atlas Spine maior que a textura maxima da GPU: regioes além do limite ficam
    # invisíveis. O log informa max_texture; divide qualquer pagina que exceda.
    feitos_atlas = []
    m_txt = re.search(r"max_texture\s*=\s*(\d+)", txt, re.I)
    if www and m_txt:
        limite = int(m_txt.group(1))
        if 1024 <= limite <= 16384:
            feitos_atlas = dividir_atlas_spine_grande(www, limite)
            if feitos_atlas:
                print("[CORRECAO ATLAS] paginas Spine divididas para caber em %dpx:" % limite)
                for linha in feitos_atlas:
                    print("   - %s" % linha)

    aplicados = []
    corrigidas = []
    if www and desativar:
        ok = _desativar_no_plugins_js(www, desativar)
        aplicados = list(ok)
        if ok:
            print("[APLICADO] Desativados no port: %s" % ", ".join(ok))
        rest = [n for n in desativar if n not in ok]
        if rest:
            print("AVISO: ja desativados ou nao listados em plugins.js: %s" % ", ".join(rest))

    if www and png_ruins:
        img = os.path.join(www, "img")
        print("Log tem %d imagem(ns) 'invalid preparation PNG'; verificando assinaturas em img/..." % png_ruins)
        if os.path.isdir(img):
            corrigidas = cmd_sanear_imagens(img, int(jobs)) or []

    # aprende: o plugin vai para a lista permanente (global so apos aparecer em 2 jogos)
    bl_path = os.environ.get("PORTLANS_BLOCKLIST", "")
    if bl_path and desativar and jogo:
        bl = _blocklist_extra()
        novos = []
        for n in desativar:
            ent = bl.setdefault(n.lower(), {"motivo": "falhou em logs reais do pmjs", "jogos": []})
            if jogo not in ent["jogos"]:
                ent["jogos"].append(jogo)
                ent["ultima"] = datetime.date.today().isoformat()
            if len(ent["jogos"]) >= 2:
                novos.append(n)
        try:
            os.makedirs(os.path.dirname(os.path.abspath(bl_path)), exist_ok=True)
            with open(bl_path, "w", encoding="utf-8", newline="\n") as f:
                json.dump(bl, f, ensure_ascii=False, indent=1)
            print("Lista aprendida atualizada: %s" % bl_path)
            if novos:
                print("Agora bloqueados em TODOS os ports novos (2+ jogos): %s" % ", ".join(novos))
            else:
                print("Cada plugin entra na lista global quando falha em 2 jogos diferentes.")
        except OSError as e:
            print("AVISO: nao consegui gravar a lista aprendida (%s)." % e)

    if not (desativar or png_ruins or cand or feitos_spine or feitos_atlas):
        print("Nada a corrigir automaticamente neste log. Se o jogo ainda trava, mande o log completo.")
    if not www:
        sys.exit(3)
    if (aplicados or corrigidas or desativar or cand or png_ruins or feitos_spine or feitos_atlas):
        _exportar_correcao(www, log_path, jogo, aplicados, corrigidas, desativar, cand, quarent, tem_guardian)
        registrar_correcao_documento(jogo, log_path, aplicados, corrigidas, quarent, feitos_spine, feitos_atlas)
    print("Pronto. Teste o jogo de novo no aparelho e, se precisar, rode de novo com o novo log.")


JS_GUARDIAN = r'''
//=============================================================================
// NM_PortGuardian.js v1.0 - Corretor automatico em tempo real (RPG Maker MV/MZ no pmjs)
// Objetivo: o jogo nao fica em tela preta nem fecha por erro de plugin/imagem/audio.
// Sem erro, nao altera dados, saves, mapas, eventos nem o visual.
//=============================================================================
/*:
 * @plugindesc v1.0 Guardian: evita tela preta/crash, isola plugins com erro e registra a saude no log.
 * @author PortLans
 * @param enabled
 * @default true
 * @param profile
 * @default MEDIO
 * @param bootTimeoutSec
 * @default 30
 * @param quarantineAfter
 * @default 3
 * @param heartbeatSec
 * @default 30
 */
(function () {
  'use strict';
  var NAME = 'NM_PortGuardian';
  var PREFIX = '[NM_PortGuardian] ';
  var VER = '1.0';
  var G = (typeof window !== 'undefined') ? window : ((typeof globalThis !== 'undefined') ? globalThis : null);
  if (!G || G.__NM_PortGuardianLoaded) return;
  G.__NM_PortGuardianLoaded = true;

  var P = {};
  try { if (typeof PluginManager !== 'undefined' && PluginManager.parameters) P = PluginManager.parameters(NAME) || {}; } catch (e) {}
  function bool(v, d) { return (v == null || v === '') ? d : /^(true|1|on)$/i.test(String(v)); }
  function num(v, d, lo) { var n = parseInt(v, 10); return isFinite(n) ? Math.max(lo, n) : d; }
  function log(level, s) {
    try { var c = (typeof console !== 'undefined') ? console : null; if (!c) return; var fn = c[level] || c.log; fn.call(c, PREFIX + s); } catch (e) {}
  }
  if (!bool(P.enabled, true)) return;

  var PROFILE = String(P.profile || 'MEDIO');
  var BOOT_TIMEOUT = num(P.bootTimeoutSec, 30, 8) * 1000;
  var QN = num(P.quarantineAfter, 3, 1);
  var HEARTBEAT = num(P.heartbeatSec, 30, 10) * 1000;

  var st = {
    t0: Date.now(), frames: 0, lastEnter: 0, lastExit: 0, errors: 0, recovered: 0, restarts: 0,
    blanks: 0, audioSwallowed: 0, quarantined: [], byPlugin: {}, recent: [], lastErrAt: 0,
    bootOk: false, scene: '', sceneSince: Date.now(), fpsMap: 0, polyfills: [], hooks: []
  };
  var seen = {}, isolated = {}, released = {}, forcedBoot = false, stormLogged = false;

  // Classes que ja existiam no carregamento (nucleo do RPG Maker): nunca isoladas por inteiro.
  var CORE = {};
  try {
    Object.getOwnPropertyNames(G).forEach(function (k) {
      try { if (typeof G[k] === 'function') CORE[k] = 1; } catch (e) {}
    });
  } catch (e0) {}

  function resolveGlobal(name) {
    if (!/^[A-Za-z_$][\w$]*$/.test(name)) return null;
    try { var v = (0, eval)(name); return (typeof v === 'function') ? v : null; } catch (e) { return null; }
  }
  function pluginFromStack(stack) {
    var m = /plugins[\/\\]([^\/\\:()]+?)\.js/i.exec(String(stack || ''));
    return m ? m[1] : null;
  }
  function sceneName() {
    try {
      var s = SceneManager._scene;
      return (s && s.constructor && s.constructor.name) ? s.constructor.name : '';
    } catch (e) { return ''; }
  }

  // ------------------------------------------------------------ 1. polyfills
  try {
    if (typeof G.MediaRecorder === 'undefined') {
      var MR = function () { this.state = 'inactive'; this.mimeType = ''; this.ondataavailable = null; this.onstop = null; this.onerror = null; };
      MR.prototype.start = function () { this.state = 'recording'; };
      MR.prototype.stop = function () { this.state = 'inactive'; };
      MR.prototype.pause = MR.prototype.resume = MR.prototype.requestData = function () {};
      MR.prototype.addEventListener = MR.prototype.removeEventListener = function () {};
      MR.isTypeSupported = function () { return false; };
      G.MediaRecorder = MR;
      st.polyfills.push('MediaRecorder');
    }
  } catch (ep) {}

  // ---------------------------------------------------- 2. imagens problematicas
  function eachBitmap(fn) {
    try {
      var ic = ImageManager._imageCache;
      if (ic && ic._items) { for (var k in ic._items) { var it = ic._items[k]; if (it && it.bitmap) fn(it.bitmap, k); } }
    } catch (e) {}
    try {
      var c = ImageManager._cache;
      if (c) { for (var k2 in c) { var b = c[k2]; if (b && typeof b.isReady === 'function') fn(b, k2); } }
    } catch (e2) {}
  }
  function blank(b) {
    var ok = false;
    try { if (typeof b.resize === 'function') { b.resize(1, 1); b._loadingState = 'loaded'; ok = true; } } catch (e) {}
    try { b._loadingState = 'loaded'; } catch (e2) {}
    if (!ok) { try { b.isReady = function () { return true; }; b.isError = function () { return false; }; } catch (e3) {} }
    st.blanks++;
    return ok;
  }
  function blankWhere(pred, why) {
    var n = 0;
    eachBitmap(function (b, k) {
      var hit = false;
      try { hit = pred(b); } catch (e) {}
      if (!hit) return;
      blank(b); n++;
      if (st.blanks <= 8) log('warn', 'IMAGEM ' + why + ' substituida por vazio: ' + String((b && b.url) || k).slice(0, 120));
    });
    return n;
  }
  function blankErrored() { return blankWhere(function (b) { return b.isError && b.isError(); }, 'AUSENTE/CORROMPIDA'); }
  function blankPending() { return blankWhere(function (b) { return b.isReady && !b.isReady() && !(b.isError && b.isError()); }, 'TRAVADA'); }

  try {
    if (typeof ImageManager !== 'undefined' && typeof ImageManager.isReady === 'function') {
      var _imgReady = ImageManager.isReady;
      ImageManager.isReady = function () {
        try { return _imgReady.apply(this, arguments); }
        catch (e) {
          if (/Failed to load/i.test(String(e && e.message))) { blankErrored(); return false; }
          throw e;
        }
      };
      st.hooks.push('imagem-ausente');
    }
  } catch (e1) {}

  try {
    if (typeof AudioManager !== 'undefined' && typeof AudioManager.checkWebAudioError === 'function') {
      var _chkAudio = AudioManager.checkWebAudioError;
      AudioManager.checkWebAudioError = function () {
        try { return _chkAudio.apply(this, arguments); }
        catch (e) {
          st.audioSwallowed++;
          if (st.audioSwallowed <= 3) log('warn', 'AUDIO AUSENTE/CORROMPIDO ignorado: ' + String(e && e.message).slice(0, 120));
        }
      };
      st.hooks.push('audio-ausente');
    }
  } catch (e2) {}

  // ------------------------------------------------- 3. erros: contar, isolar, seguir
  function note(e, where) {
    var now = Date.now();
    st.errors++; st.lastErrAt = now;
    st.recent.push(now);
    while (st.recent.length && now - st.recent[0] > 5000) st.recent.shift();
    var msg = (e && e.message) ? String(e.message) : String(e);
    var pl = pluginFromStack(e && e.stack) || 'nucleo/desconhecido';
    var rec = st.byPlugin[pl] || (st.byPlugin[pl] = { n: 0, last: '' });
    rec.n++; rec.last = msg.slice(0, 100);
    var key = pl + '|' + msg.slice(0, 60);
    var c = seen[key] = (seen[key] || 0) + 1;
    if (c <= 3 || c % 200 === 0) log('warn', 'ERRO CAPTURADO (' + where + ') plugin=' + pl + ' x' + c + ': ' + msg.slice(0, 150));
  }

  // Isola o metodo de uma classe DE PLUGIN (nao do nucleo) que falhou: passa a ignorar o erro e,
  // apos QN falhas, vira no-op. Assim um efeito quebrado (ex.: Spine) nao derruba o jogo.
  function isolateFromStack(stack) {
    var lines = String(stack || '').split('\n');
    for (var i = 0; i < lines.length && i < 12; i++) {
      var m = /at (?:new )?([A-Za-z_$][\w$]*)\.([A-Za-z_$][\w$]*) \(([^)]*)\)/.exec(lines[i]);
      if (!m) continue;
      var cls = m[1], meth = m[2], file = m[3];
      if (!/plugins[\/\\]/i.test(file) || /NM_Port/i.test(file) || meth === 'wrapped') continue;
      if (CORE[cls]) {
        var pn = pluginFromStack(file);
        if (!isolated['core:' + pn]) { isolated['core:' + pn] = 1; log('warn', 'PLUGIN PROBLEMATICO: ' + pn + ' (altera ' + cls + '.' + meth + '); se persistir, desative-o no PortLans'); }
        return false;
      }
      var key = cls + '.' + meth;
      if (isolated[key]) return true;
      var C = resolveGlobal(cls);
      if (!C || !C.prototype || typeof C.prototype[meth] !== 'function') continue;
      isolated[key] = true;
      var orig = C.prototype[meth], fails = 0, pname = pluginFromStack(file);
      // Nunca desativa metodo compartilhado de renderizacao Spine: um unico
      // modelo ausente apagaria personagens e cenario inteiros.
      var semQuarentena = /^Sprite_Spine\.(updateSkeleton|update)$/.test(key);
      C.prototype[meth] = function () {
        try { return orig.apply(this, arguments); }
        catch (err) {
          fails++;
          if (fails >= QN && !semQuarentena) {
            C.prototype[meth] = function () {};
            st.quarantined.push(key + '@' + pname);
            log('warn', 'QUARENTENA: ' + key + ' (plugin ' + pname + ') desativado apos ' + fails + ' falhas; o jogo continua');
          }
        }
      };
      log('warn', 'ISOLADO: ' + key + ' (plugin ' + pname + ') agora protegido contra erros');
      return true;
    }
    return false;
  }

  function kick() {
    try {
      if (typeof SceneManager === 'undefined') return;
      if (SceneManager._stopped) SceneManager._stopped = false;
      if (typeof SceneManager.requestUpdate === 'function') SceneManager.requestUpdate();
      else if (typeof Graphics !== 'undefined' && typeof Graphics.startGameLoop === 'function') Graphics.startGameLoop();
    } catch (e) {}
  }
  function loopDead() {
    var now = Date.now();
    return st.frames > 0 && (now - st.lastExit) > 2500 && (now - st.lastEnter) > 2500;
  }
  // Depois de um erro, confirma por RAF + espera que o loop realmente morreu antes de reinicia-lo
  // (evita criar um segundo loop quando o jogo so esta lento).
  function scheduleRestart() {
    setTimeout(function () {
      try {
        if (typeof requestAnimationFrame !== 'function') { if (loopDead()) { st.restarts++; kick(); } return; }
        requestAnimationFrame(function () {
          setTimeout(function () {
            if (loopDead()) {
              st.restarts++; kick();
              if (st.restarts <= 5) log('warn', 'LOOP REINICIADO apos erro (reinicios=' + st.restarts + ')');
            }
          }, 2600);
        });
      } catch (e) {}
    }, 200);
  }

  function handleError(e, where) {
    note(e, where);
    if (/Failed to load/i.test(String(e && e.message)) || (e instanceof Array && e[0] === 'LoadError')) { blankErrored(); }
    if (st.recent.length > 200) {
      if (!stormLogged) { stormLogged = true; log('error', 'TEMPESTADE DE ERROS (' + st.recent.length + ' em 5s): repassando ao tratador original do jogo'); }
      return false;
    }
    if (st.frames < 1) return false; // erro na inicializacao, antes do 1o quadro
    isolateFromStack(e && e.stack);
    st.recovered++;
    scheduleRestart();
    return true;
  }

  try {
    if (typeof SceneManager !== 'undefined') {
      if (typeof SceneManager.catchException === 'function') {
        var _catch = SceneManager.catchException;
        SceneManager.catchException = function (e) {
          try { if (handleError(e, 'quadro')) return; } catch (x) {}
          return _catch.apply(this, arguments);
        };
        st.hooks.push('catchException');
      }
      if (typeof SceneManager.onError === 'function') {
        var _onErr = SceneManager.onError;
        SceneManager.onError = function (ev) {
          try {
            var err = (ev && ev.error) || { message: (ev && ev.message) || 'erro', stack: String((ev && ev.filename) || '') + ':' + String((ev && ev.lineno) || '') };
            if (handleError(err, 'janela')) { try { if (ev && ev.preventDefault) ev.preventDefault(); } catch (y) {} return; }
          } catch (x) {}
          return _onErr.apply(this, arguments);
        };
        st.hooks.push('onError');
      }
      if (typeof SceneManager.update === 'function') {
        var _upd = SceneManager.update;
        SceneManager.update = function () {
          st.lastEnter = Date.now(); st.frames++;
          try { return _upd.apply(this, arguments); } finally { st.lastExit = Date.now(); }
        };
        st.hooks.push('watchdog');
      }
    }
  } catch (e3) {}

  // --------------------------------------------- 4. cena travada / boot / saude
  var lastFrames = 0, lastTick = Date.now(), lastBeat = Date.now(), beatFrames = 0, fpsSum = 0, fpsN = 0;
  function tick() {
    try {
      var now = Date.now(), sc = sceneName();
      if (sc !== st.scene) { st.scene = sc; st.sceneSince = now; }
      var started = true;
      try { if (typeof SceneManager._sceneStarted !== 'undefined') started = !!SceneManager._sceneStarted; } catch (e) {}
      var stuck = now - st.sceneSince;

      if (!st.bootOk && sc && sc !== 'Scene_Boot') {
        st.bootOk = true;
        log('info', 'BOOT OK: chegou em ' + sc + ' apos ' + ((now - st.t0) / 1000).toFixed(1) + 's');
      }
      if (st.frames === 0 && (now - st.t0) > BOOT_TIMEOUT && !released.noloop) {
        released.noloop = true;
        var worst = Object.keys(st.byPlugin).sort(function (a, b) { return st.byPlugin[b].n - st.byPlugin[a].n; }).slice(0, 3).join(', ');
        log('error', 'ALERTA: o loop do jogo nao iniciou em ' + (BOOT_TIMEOUT / 1000) + 's (frames=0). Plugins com erro: ' + (worst || 'nenhum capturado'));
      }
      if (sc && !started && stuck > BOOT_TIMEOUT && !released[sc]) {
        released[sc] = true;
        var n = blankPending();
        log('warn', 'CENA TRAVADA: ' + sc + ' ha ' + Math.round(stuck / 1000) + 's sem iniciar; ' + n + ' imagem(ns) pendente(s) liberada(s)');
      }
      if (sc === 'Scene_Boot' && !started && stuck > BOOT_TIMEOUT * 2 && !forcedBoot) {
        try {
          if (typeof DataManager !== 'undefined' && DataManager.isDatabaseLoaded && DataManager.isDatabaseLoaded()) {
            SceneManager._scene.isReady = function () { return true; };
            forcedBoot = true;
            log('warn', 'BOOT FORCADO: banco de dados carregado, mas recursos nao respondiam; seguindo para o titulo');
          }
        } catch (e) {}
      }
      if (st.lastErrAt && (now - st.lastErrAt) < 15000 && loopDead() && st.restarts < 20) {
        st.restarts++; kick();
        if (st.restarts <= 5) log('warn', 'WATCHDOG: loop parado apos erro; reiniciado (reinicios=' + st.restarts + ')');
      }

      var dt = (now - lastTick) / 1000;
      if (dt > 0.5) {
        var fps = (st.frames - lastFrames) / dt;
        lastFrames = st.frames; lastTick = now;
        if (sc === 'Scene_Map') { fpsSum += fps; fpsN++; st.fpsMap = fpsSum / fpsN; if (fpsN > 40) { fpsSum = st.fpsMap * 20; fpsN = 20; } }
      }
      if (now - lastBeat >= HEARTBEAT) { lastBeat = now; beat(now); }
    } catch (e) {}
  }
  function beat(now) {
    var recent = 0;
    for (var i = 0; i < st.recent.length; i++) if (now - st.recent[i] < HEARTBEAT) recent++;
    var saude = recent === 0 ? 'SAUDAVEL' : (recent <= 10 ? 'ATENCAO(corrigido)' : 'CRITICO');
    var top = Object.keys(st.byPlugin).sort(function (a, b) { return st.byPlugin[b].n - st.byPlugin[a].n; }).slice(0, 3)
      .map(function (k) { return k + ':' + st.byPlugin[k].n; }).join(',');
    var opt = st.fpsMap > 0 ? (st.fpsMap >= 50 ? 'NAO NECESSARIA' : 'RECOMENDADA') : 'sem dados';
    log('info', 'SAUDE=' + saude + ' cena=' + (st.scene || '-') + ' quadros=' + st.frames + ' fpsMapa~' + (st.fpsMap ? st.fpsMap.toFixed(0) : '-') +
      ' erros=' + st.errors + ' recuperados=' + st.recovered + ' quarentena=' + st.quarantined.length + ' imagensVazias=' + st.blanks +
      ' reinicios=' + st.restarts + ' | otimizacao=' + opt + (top ? ' | plugins_com_erro=' + top : ''));
  }
  try { setInterval(tick, 1000); } catch (e4) {}

  var eng = '?';
  try { if (typeof Utils !== 'undefined') eng = Utils.RPGMAKER_NAME + ' ' + Utils.RPGMAKER_VERSION; } catch (e5) {}
  log('info', 'ATIVO v' + VER + ' | engine=' + eng + ' | perfil=' + PROFILE + ' | protecoes=[' + (st.hooks.join(', ') || 'nenhuma') + ']' +
    (st.polyfills.length ? ' | polyfills=[' + st.polyfills.join(', ') + ']' : '') + ' | bootTimeout=' + (BOOT_TIMEOUT / 1000) + 's');
})();
'''


def cmd_guardian(www, perfil="MEDIO"):
    pjs = os.path.join(www, "js", "plugins.js")
    if not os.path.isfile(pjs):
        print("      AVISO: plugins.js ausente; NM_PortGuardian nao instalado.")
        return
    pdir = os.path.join(www, "js", "plugins")
    os.makedirs(pdir, exist_ok=True)
    with open(os.path.join(pdir, "NM_PortGuardian.js"), "w", encoding="utf-8", newline="\n") as f:
        f.write(JS_GUARDIAN.lstrip("\n"))
    raw = open(pjs, "r", encoding="utf-8-sig").read()
    loc = localizar_plugins(raw)
    if not loc:
        print("      AVISO: lista de plugins nao localizada; NM_PortGuardian nao registrado.")
        return
    ini, fim = loc
    trecho = raw[ini + 1:fim]
    entradas = []
    for a, b in _objetos_plugins_array(trecho):
        seg = trecho[a:b]
        try: obj = json.loads(_limpar_json(seg))
        except Exception: continue
        if isinstance(obj, dict) and obj.get("name") == "NM_PortGuardian":
            entradas.append((a, b, obj))
    if len(entradas) > 1:
        print("      ERRO: NM_PortGuardian duplicado (%d entradas); nenhuma alteracao feita." % len(entradas))
        return
    if len(entradas) == 1:
        a, b, obj = entradas[0]
        if obj.get("status") is True:
            print("      NM_PortGuardian ja registrado e ativo (status=true).")
            return
        if obj.get("status") is not False:
            print("      ERRO: status do NM_PortGuardian ambiguo; nenhuma alteracao feita.")
            return
        seg = trecho[a:b]
        novo_seg, n = re.subn(r'([\"\']status[\"\']\s*:\s*)false\b', r'\1true', seg, count=1)
        if n != 1:
            print("      ERRO: nao foi possivel reativar NM_PortGuardian com seguranca.")
            return
        novo = raw[:ini+1] + trecho[:a] + novo_seg + trecho[b:] + raw[fim:]
        with open(pjs, "w", encoding="utf-8", newline="\n") as f: f.write(novo)
        print("      NM_PortGuardian reativado (somente status=false -> true; parametros preservados).")
        return
    boot = {"LEVE": "20", "MEDIO": "30", "PESADO": "60"}.get(perfil, "30")
    ent = {"name": "NM_PortGuardian", "status": True,
           "description": "Corretor automatico em tempo real (anti tela preta/crash)",
           "parameters": {"enabled": "true", "profile": perfil, "bootTimeoutSec": boot,
                          "quarantineAfter": "3", "heartbeatSec": "30"}}
    entrada = json.dumps(ent, ensure_ascii=False, separators=(",", ":"))
    sep = ",\n" if trecho.strip() else "\n"
    with open(pjs, "w", encoding="utf-8", newline="\n") as f:
        f.write(raw[:ini + 1] + "\n" + entrada + sep + raw[ini + 1:])
    print("      NM_PortGuardian instalado como PRIMEIRO plugin (perfil %s, boot-timeout %ss)." % (perfil, boot))





# ------------------------------------------------ 9B. compatibilidade incremental (nao altera plugins do jogo)
JS_PORTCOMPAT = r"""
// NM_PortCompat.js v1.0 - adaptadores pontuais para PortMaster/pmjs
// Camada aditiva: nao substitui plugins do jogo, nao altera saves/mapas/eventos.
(function() {
    "use strict";
    var G = (typeof globalThis !== "undefined") ? globalThis : window;
    var D = G.document;
    if (!G || G.__NM_PortCompat_v10) return;
    G.__NM_PortCompat_v10 = true;
    var PREFIX = "[NM_PortCompat] ";
    function log(msg) {
        try {
            if (G.console && G.console.warn) G.console.warn(PREFIX + msg);
        } catch (_) {}
    }
    function appendItems(target, items) {
        for (var i = 0; i < items.length; i++) {
            var item = items[i];
            if (item && typeof item === "object" && item.nodeType) {
                target.appendChild(item);
            } else {
                target.appendChild(D.createTextNode(String(item)));
            }
        }
    }

    // Plugins de controles mobile podem usar Element.append, ausente em algumas builds DOM do pmjs.
    // Implementa apenas quando a API realmente nao existe.
    try {
        if (D && D.body && typeof D.body.append !== "function") {
            D.body.append = function() { appendItems(this, arguments); };
            log("polyfill document.body.append ativo (compatibilidade DOM).");
        }
        if (G.Element && G.Element.prototype &&
            typeof G.Element.prototype.append !== "function") {
            G.Element.prototype.append = function() { appendItems(this, arguments); };
            log("polyfill Element.append ativo.");
        }
    } catch (e) {
        log("polyfill DOM nao aplicado: " + String(e && e.message || e));
    }

    // projeto de teste MV (log 1): controles mobile escrevem img.dataset.imgCold/imgHot.
    // O DOM do pmjs nao entrega 'dataset' em elementos criados via createElement,
    // then o update de quadro lanca erro e o watchdog reinicia o loop 5 vezes.
    try {
        if (G.Element && G.Element.prototype && !("dataset" in G.Element.prototype)) {
            Object.defineProperty(G.Element.prototype, "dataset", {
                configurable: true,
                get: function() {
                    if (!this.__nmPortDataset) this.__nmPortDataset = {};
                    return this.__nmPortDataset;
                }
            });
            log("polyfill Element.dataset ativo (controles mobile).");
        }
        if (D && D.createElement && !("dataset" in D.createElement("div"))) {
            log("AVISO: createElement ainda sem dataset; verificar Element.prototype.");
        }
    } catch (e) {
        log("polyfill dataset nao aplicado: " + String(e && e.message || e));
    }

    // MZ: uma fonte opcional ausente nao pode manter o boot preso em tentativas
    // infinitas. O navegador usa a fonte generica de fallback do sistema.
    try {
        var FM = G.FontManager;
        if (FM && typeof FM.load === "function" && !FM.__NM_PortCompatFont) {
            var loadFontOriginal = FM.load;
            FM.load = function(family, filename) {
                var isKnownOptionalFont = /yasashisagothicbold-v2\.woff2/i.test(String(filename || ""));
                if (isKnownOptionalFont && this._states && this._states[family] === "error") {
                    this._states[family] = "loaded";
                    log("fonte opcional indisponivel; fallback generico liberado: " + filename);
                    return;
                }
                try {
                    return loadFontOriginal.apply(this, arguments);
                } catch (e) {
                    if (isKnownOptionalFont) {
                        if (this._states) this._states[family] = "loaded";
                        log("falha ao carregar fonte opcional; boot liberado com fallback: " + filename);
                        return;
                    }
                    throw e;
                }
            };
            FM.__NM_PortCompatFont = true;
        }
    } catch (e) {
        log("adaptador de fonte nao aplicado: " + String(e && e.message || e));
    }

    // MV/MZ + PIXI: protege somente o caso observado no log em que uma imagem
    // ainda esta com base 0x0/1x1 e recebe recorte de personagem 48x48.
    // O update normal do sprite tentara novamente quando o Bitmap ficar pronto.
    try {
        var SP = G.Sprite && G.Sprite.prototype;
        if (SP && typeof SP.setFrame === "function" && !SP.__NM_PortCompatFrame) {
            var setFrameOriginal = SP.setFrame;
            SP.setFrame = function(x, y, width, height) {
                var bitmap = this._bitmap;
                if (bitmap && Number(width) > 1 && Number(height) > 1) {
                    var bw = Number(bitmap.width || 0);
                    var bh = Number(bitmap.height || 0);
                    if (bw <= 1 || bh <= 1) {
                        if (!this.__NM_PortCompatDeferredFrame) {
                            this.__NM_PortCompatDeferredFrame = true;
                            log("recorte de sprite adiado enquanto bitmap esta 0x0/1x1; aguardando carregamento.");
                        }
                        return;
                    }
                }
                this.__NM_PortCompatDeferredFrame = false;
                return setFrameOriginal.apply(this, arguments);
            };
            SP.__NM_PortCompatFrame = true;
        }
    } catch (e) {
        log("protecao de recorte nao aplicada: " + String(e && e.message || e));
    }

    // Diagnostico sem alterar metodos de renderizacao nativos do jogo.
    try {
        var P = G.PIXI;
        if (P && P.Sprite && P.Sprite.prototype && G.Sprite && G.Sprite.prototype &&
            G.Sprite.prototype._renderWebGL &&
            G.Sprite.prototype._renderWebGL !== P.Sprite.prototype._renderWebGL) {
            log("detectado override de Sprite._renderWebGL; mantido intacto por seguranca.");
        }
    } catch (_) {}
})();
"""

def cmd_portcompat(www):
    pjs = os.path.join(www, "js", "plugins.js")
    if not os.path.isfile(pjs):
        print("      AVISO: plugins.js ausente; NM_PortCompat ignorado.")
        return
    pdir = os.path.join(www, "js", "plugins")
    os.makedirs(pdir, exist_ok=True)
    plugin_path = os.path.join(pdir, "NM_PortCompat.js")
    with open(plugin_path, "w", encoding="utf-8", newline="\n") as f:
        f.write(JS_PORTCOMPAT.lstrip("\n"))

    raw = open(pjs, "r", encoding="utf-8-sig").read()
    loc = localizar_plugins(raw)
    if not loc:
        print("      AVISO: lista de plugins nao localizada; NM_PortCompat nao registrado.")
        return
    ini, fim = loc
    trecho = raw[ini + 1:fim]
    objetos = _objetos_plugins_array(trecho)
    encontrados = []
    for a, b in objetos:
        try:
            obj = json.loads(_limpar_json(trecho[a:b]))
        except Exception:
            continue
        if isinstance(obj, dict) and obj.get("name") == "NM_PortCompat":
            encontrados.append((a, b, obj))
    if len(encontrados) > 1:
        print("      ERRO: NM_PortCompat duplicado; nenhuma alteracao em plugins.js.")
        return
    if encontrados:
        print("      NM_PortCompat atualizado; entrada existente preservada.")
        return

    ent = {"name": "NM_PortCompat", "status": True,
           "description": "Adaptadores pontuais DOM/fonte/bitmap para pmjs",
           "parameters": {"enabled": "true"}}
    entrada = json.dumps(ent, ensure_ascii=False, separators=(",", ":"))

    # Mantem o Guardian como primeiro plugin. O adaptador fica logo depois dele,
    # antes dos plugins originais do jogo, para fornecer polyfills a tempo.
    guardian = None
    for a, b in objetos:
        try:
            obj = json.loads(_limpar_json(trecho[a:b]))
        except Exception:
            continue
        if isinstance(obj, dict) and obj.get("name") == "NM_PortGuardian":
            guardian = (a, b)
            break

    if guardian:
        a, b = guardian
        tail = trecho[b:]
        m = re.match(r"(\s*,\s*)", tail)
        if m:
            pos = b + len(m.group(1))
            novo_trecho = trecho[:pos] + entrada + ",\n" + trecho[pos:]
        else:
            novo_trecho = trecho[:b] + ",\n" + entrada + trecho[b:]
    elif objetos:
        pos = objetos[0][0]
        novo_trecho = trecho[:pos] + entrada + ",\n" + trecho[pos:]
    else:
        novo_trecho = "\n" + entrada + "\n"

    novo = raw[:ini + 1] + novo_trecho + raw[fim:]
    with open(pjs, "w", encoding="utf-8", newline="\n") as f:
        f.write(novo)
    print("      NM_PortCompat v1.0 instalado apos o Guardian (polyfills condicionais; sem alterar plugins originais).")


# ------------------------------------------------ 10. plugins extras do usuario
def cmd_plugins_extras(www, pasta):
    """Injeta em todo port novo os .js que o usuario colocou na pasta 3 (extras)."""
    if not pasta or not os.path.isdir(pasta):
        return
    fontes = sorted(f for f in os.listdir(pasta)
                    if f.lower().endswith(".js") and os.path.isfile(os.path.join(pasta, f)))
    if not fontes:
        return
    pjs = os.path.join(www, "js", "plugins.js")
    pdir = os.path.join(www, "js", "plugins")
    if not os.path.isfile(pjs):
        print("      AVISO: plugins.js ausente; plugins extras nao injetados.")
        return
    raw = open(pjs, "r", encoding="utf-8-sig").read()
    loc = localizar_plugins(raw)
    if not loc:
        print("      AVISO: lista de plugins nao localizada; plugins extras nao injetados.")
        return
    ini, fim = loc
    trecho = raw[ini + 1:fim]
    os.makedirs(pdir, exist_ok=True)
    entradas = []
    for f in fontes:
        nome = f[:-3]
        dst = os.path.join(pdir, f)
        shutil.copy2(os.path.join(pasta, f), dst)
        acao, sig, motivo = _classificar_plugin(nome, pdir)
        if acao == "DESATIVAR":
            try:
                os.remove(dst)
            except OSError:
                pass
            print("      Plugin extra RECUSADO: %s (%s)" % (nome, motivo))
            continue
        if re.search(r'"name"\s*:\s*"%s"' % re.escape(nome), trecho):
            print("      Plugin extra atualizado: %s (ja registrado)." % nome)
            continue
        ent = {"name": nome, "status": True, "description": "plugin extra do usuario", "parameters": {}}
        entradas.append(json.dumps(ent, ensure_ascii=False, separators=(",", ":")))
        print("      Plugin extra injetado: %s" % nome)
    if entradas:
        sep = ",\n" if trecho.strip() and not trecho.rstrip().endswith(",") else "\n"
        with open(pjs, "w", encoding="utf-8", newline="\n") as fh:
            fh.write(raw[:fim] + sep + ",\n".join(entradas) + raw[fim:])



JS_STRETCH = r'''
//=============================================================================
// NM_PortStretch.js v1.0 - Estica o jogo para preencher a tela do aparelho,
// sem mudar a resolucao original (cenario e sprites continuam no lugar).
// Mantem o toque alinhado com a imagem esticada. Nao altera dados do jogo.
//=============================================================================
/*:
 * @plugindesc v1.0 Estica o jogo para tela cheia mantendo a resolucao original (PortLans).
 * @author PortLans
 */
(function () {
  'use strict';
  var PREFIX = '[NM_PortStretch] ';
  var G = (typeof window !== 'undefined') ? window : null;
  if (!G || G.__NM_PortStretchLoaded) return;
  G.__NM_PortStretchLoaded = true;

  function log(s) { try { console.log(PREFIX + s); } catch (e) {} }

  // Estica o canvas do jogo ate ocupar a tela, sem margens do centralizador do core.
  function apply() {
    try {
      if (typeof Graphics === 'undefined' || !Graphics || !Graphics._canvas) return false;
      var c = Graphics._canvas;
      var w = window.innerWidth, h = window.innerHeight;
      if (!w || !h) return false;
      c.style.position = 'absolute';
      c.style.left = '0px';
      c.style.top = '0px';
      c.style.marginLeft = '0px';
      c.style.marginTop = '0px';
      c.style.width = w + 'px';
      c.style.height = h + 'px';
      if (document.body) document.body.style.backgroundColor = '#000';
      return true;
    } catch (e) { return false; }
  }

  // Converte posicao da tela (pagina) para coordenada do jogo, levando em conta o esticamento.
  function pageToGame(px, py) {
    var c = Graphics._canvas;
    var r = c.getBoundingClientRect();
    var gw = Graphics._width || c.width;
    var gh = Graphics._height || c.height;
    var x = (px - r.left) * gw / (r.width || gw);
    var y = (py - r.top) * gh / (r.height || gh);
    return { x: Math.round(x), y: Math.round(y) };
  }

  var ok = false;
  function install() {
    if (typeof Graphics === 'undefined' || !Graphics) return;
    // Toque: o core converte a posicao do dedo com _pageToCanvasX/Y; redefine para a tela esticada.
    if (typeof Graphics._pageToCanvasX === 'function') {
      Graphics._pageToCanvasX = function (px) { return pageToGame(px, 0).x; };
    }
    if (typeof Graphics._pageToCanvasY === 'function') {
      Graphics._pageToCanvasY = function (py) { return pageToGame(0, py).y; };
    }
    ok = apply();
    setInterval(apply, 500);
    window.addEventListener('resize', apply);
    log('ATIVO v1.0 | tela esticada para ' + window.innerWidth + 'x' + window.innerHeight +
        ' | resolucao do jogo mantida (' + (Graphics._width || '?') + 'x' + (Graphics._height || '?') + ')');
  }

  // Espera o Graphics existir (ele e criado no boot do jogo).
  var tries = 0;
  var t = setInterval(function () {
    tries++;
    if (typeof Graphics !== 'undefined' && Graphics && Graphics._canvas) {
      clearInterval(t);
      install();
    } else if (tries > 200) {
      clearInterval(t);
      log('AVISO: canvas do jogo nao encontrado; tela nao foi esticada.');
    }
  }, 50);
})();
'''


# ---------------------------------------------------------- HTML essencial
def cmd_html(www):
    """Garante um index.html util no pmjs e avisa sobre scripts ausentes.

    Alguns APKs chegam sem index.html ou com a caixa errada (ja normalizada
    na etapa 2). Aqui ele e recriado com APENAS as tags de script cujos
    arquivos realmente existem, na ordem correta MV/MZ, preservando CRLF
    quando o arquivo ja existe.
    """
    idx = os.path.join(www, "index.html")
    mz = os.path.isfile(os.path.join(www, "js", "rmmz_core.js"))
    base = [
        "js/libs/pixi.js", "js/libs/pixi-tilemap.js", "js/libs/pixi-picture.js",
        "js/libs/fpsmeter.js", "js/libs/lz-string.js",
        "js/libs/iphone-inline-video.browser.js", "js/libs/pixi-spine.js",
    ]
    core = (["js/rmmz_core.js", "js/rmmz_managers.js", "js/rmmz_objects.js",
             "js/rmmz_scenes.js", "js/rmmz_sprites.js", "js/rmmz_windows.js"]
            if mz else
            ["js/rpg_core.js", "js/rpg_managers.js", "js/rpg_objects.js",
             "js/rpg_scenes.js", "js/rpg_sprites.js", "js/rpg_windows.js"])
    principal = ["js/plugins.js", "js/main.js"]
    existentes = [p for p in base + core + principal
                  if os.path.isfile(os.path.join(www, p.replace("/", os.sep)))]

    if not os.path.isfile(idx):
        tags = "\n".join('    <script type="text/javascript" src="%s"></script>' % p
                         for p in existentes)
        html = ("<!DOCTYPE html>\n<html>\n<head>\n<meta charset=\"utf-8\">\n"
                "<meta name=\"viewport\" content=\"width=device-width, initial-scale=1, user-scalable=no\">\n"
                "<title>PortLans</title>\n<style>html,body{margin:0;padding:0;background:#000;overflow:hidden;}"
                "canvas{display:block;}</style>\n</head>\n<body>\n" + tags +
                "\n</body>\n</html>\n")
        with open(idx, "w", encoding="utf-8", newline="\n") as f:
            f.write(html)
        print("      [HTML] index.html recriado (%s, %d scripts)." %
              ("MZ" if mz else "MV", len(existentes)))
        return ["index.html recriado"]

    txt, enc = ler_texto_enc(idx)
    srcs = re.findall(r'<script[^>]+src=["\']([^"\']+)["\']', txt, re.I)
    faltando = [s for s in srcs
                if not os.path.isfile(os.path.join(www, s.replace("/", os.sep)))]
    if faltando:
        print("      [HTML] AVISO: %d script(s) apontam para arquivo ausente: %s" %
              (len(faltando), ", ".join(faltando[:5])))
    else:
        print("      [HTML] index.html presente (%d scripts verificados)." % len(srcs))

    # Script injetado via DOM fica _started=false no pmjs (BUG 6/7 do JK).
    dinamicos = 0
    pdir = os.path.join(www, "js", "plugins")
    if os.path.isdir(pdir):
        for fn in os.listdir(pdir):
            if not fn.lower().endswith(".js"):
                continue
            try:
                corpo = ler_texto_enc(os.path.join(pdir, fn))[0]
            except Exception:
                continue
            if re.search(r'createElement\(\s*["\']script|appendChild\(\s*(js|script)', corpo, re.I):
                dinamicos += 1
    if dinamicos:
        print("      [HTML] AVISO: %d plugin(s) injetam script via DOM; o pmjs nao executa (use embed)." % dinamicos)
    return []


# -------------------------------------------------- validacao de sintaxe JS
def _js_desbalanceado(code):
    """Checagem conservadora sem exigir node.

    Entende strings, comentarios, templates E expressoes regulares. Sem isso,
    um plugin com /\\{/ seria confundido com um bloco aberto e desativado a toa.
    """
    pares = {")": "(", "]": "[", "}": "{"}
    keywords_com_regex = {
        "return", "throw", "case", "delete", "void", "typeof", "instanceof",
        "in", "of", "new", "yield", "await", "do", "else",
    }
    pilha = []
    estado = "codigo"
    aspas = ""
    classe_regex = False
    pode_regex = True
    i, n = 0, len(code)
    while i < n:
        c = code[i]
        nx = code[i + 1] if i + 1 < n else ""
        if estado == "codigo":
            if c.isspace():
                i += 1; continue
            if c == "/" and nx == "/":
                estado = "linha"; i += 2; continue
            if c == "/" and nx == "*":
                estado = "bloco"; i += 2; continue
            if c == "/" and pode_regex:
                estado = "regex"; classe_regex = False; i += 1; continue
            if c == "/":
                pode_regex = True; i += 1; continue
            if c in ("\"", "'"):
                estado = "str"; aspas = c; pode_regex = False; i += 1; continue
            if c == "`":
                estado = "template"; pode_regex = False; i += 1; continue
            if c in "([{":
                pilha.append(c); pode_regex = True; i += 1; continue
            if c in ")]}":
                if not pilha or pilha[-1] != pares[c]:
                    return True
                pilha.pop(); pode_regex = False; i += 1; continue
            if c.isalpha() or c in "_$":
                j = i
                while j < n and (code[j].isalnum() or code[j] in "_$"):
                    j += 1
                pode_regex = code[i:j] in keywords_com_regex
                i = j; continue
            if c.isdigit():
                while i < n and (code[i].isdigit() or code[i] == "."):
                    i += 1
                pode_regex = False; continue
            if c in "+-*%&|^!~?:,;=<>":
                pode_regex = True; i += 1; continue
            pode_regex = True; i += 1; continue
        elif estado == "str":
            if c == "\\":
                i += 2; continue
            if c == aspas:
                estado = "codigo"; pode_regex = False
            i += 1; continue
        elif estado == "linha":
            if c == "\n":
                estado = "codigo"
            i += 1; continue
        elif estado == "bloco":
            if c == "*" and nx == "/":
                estado = "codigo"; i += 2; continue
            i += 1; continue
        elif estado == "template":
            if c == "\\":
                i += 2; continue
            if c == "`":
                estado = "codigo"; pode_regex = False
            elif c == "$" and nx == "{":
                pilha.append("{"); pode_regex = True; i += 2; continue
            i += 1; continue
        elif estado == "regex":
            if c == "\\":
                i += 2; continue
            if c == "[":
                classe_regex = True
            elif c == "]":
                classe_regex = False
            elif c == "/" and not classe_regex:
                estado = "codigo"; pode_regex = False
            elif c == "\n":
                estado = "codigo"; pode_regex = True
            i += 1; continue
    return bool(pilha)


def cmd_js_syntax(www, fix="1"):
    """Detecta JS truncado; com fix=1 desativa o plugin ruim (sem apagar)."""
    jdir = os.path.join(www, "js")
    if not os.path.isdir(jdir):
        return []
    node = shutil.which("node") or shutil.which("nodejs")
    ruins = []
    for root, _, files in os.walk(jdir):
        for fn in sorted(files):
            if not fn.lower().endswith(".js"):
                continue
            p = os.path.join(root, fn)
            try:
                txt, _ = ler_texto_enc(p)
            except Exception:
                continue
            motivo = ""
            if node:
                try:
                    r = subprocess.run([node, "--check", p], capture_output=True,
                                       text=True, timeout=30)
                    if r.returncode != 0:
                        motivo = (r.stderr or "erro de sintaxe").strip().splitlines()[0]
                except Exception as e:
                    motivo = ""
            elif _js_desbalanceado(txt):
                motivo = "delimitadores desbalanceados (sem node: checagem fallback)"
            if motivo:
                ruins.append((os.path.relpath(p, www), fn, motivo))
    if not ruins:
        print("      [JS] sintaxe OK em todos os .js de www/js.")
        return []
    for rel, fn, motivo in ruins:
        print("      [JS] FALHA %s: %s" % (rel, motivo[:160]))
    if fix == "1":
        # Usa o nome do arquivo para casar com a entrada do manifesto.
        alvos = [fn[:-3] for _, fn, _ in ruins]
        feitos = _desativar_no_plugins_js(www, alvos)
        if feitos:
            print("      [JS] plugins desativados no manifesto (arquivos preservados): %s" %
                  ", ".join(feitos))
    return ruins


# --------------------------------------- receita MZ nativa (7l automatizado)
JS_NATIVE_EXTRA = r'''

//=============================================================================
// PortLans v0.4: resolucao logica nativa 640x480 (escala 1:1, sem reamostrar).
//=============================================================================
(function () {
  'use strict';
  var W = 640;
  var H = 480;
  if (typeof Graphics === 'undefined' || !Graphics) return;

  if (typeof Graphics.resize === 'function' && !Graphics.__nmNativeResizeHooked) {
    var originalResize = Graphics.resize;
    Graphics.__nmNativeResizeHooked = true;
    Graphics.resize = function () { return originalResize.call(this, W, H); };
  }

  function patchBoot() {
    if (typeof Scene_Boot === 'undefined' || !Scene_Boot.prototype.resizeScreen) return false;
    if (Scene_Boot.__nmNativeBootHooked) return true;
    Scene_Boot.__nmNativeBootHooked = true;
    Scene_Boot.prototype.resizeScreen = function () {
      Graphics.resize(W, H);
      Graphics.defaultScale = 1;
      Graphics.boxWidth = W - 8;
      Graphics.boxHeight = H - 8;
    };
    console.info('[NM_PortStretch] RESOLUCAO NATIVA 640x480 (escala 1:1)');
    return true;
  }
  if (!patchBoot()) {
    var tries = 0;
    var timer = setInterval(function () {
      if (patchBoot() || ++tries > 400) clearInterval(timer);
    }, 25);
  }
})();

//=============================================================================
// PortLans v0.4: centraliza as CG e enquadra na tela do portatil (7l).
//=============================================================================
(function () {
  'use strict';
  var W = 640;
  var H = 480;
  var CG_SHIFT_X = %d;   // negativo = esquerda
  var CG_SHIFT_Y = 0;    // negativo = cima
  var CG_FACTOR = 0.9;   // reduz um tico em relacao ao cover
  function isCg(p) {
    if (!p || typeof p.name !== 'function') return false;
    return /^(a|cg)\//i.test(String(p.name() || ''));  // 'A black' (fade) fora
  }
  function patch() {
    if (typeof Sprite_Picture === 'undefined' || !Sprite_Picture.prototype.updateScale) return false;
    if (Sprite_Picture.__nmCgHooked) return true;
    Sprite_Picture.__nmCgHooked = true;

    var oOrigin = Sprite_Picture.prototype.updateOrigin;
    Sprite_Picture.prototype.updateOrigin = function () {
      if (isCg(this.picture())) { this.anchor.x = 0.5; this.anchor.y = 0.5; return; }
      return oOrigin.call(this);
    };
    var oPos = Sprite_Picture.prototype.updatePosition;
    Sprite_Picture.prototype.updatePosition = function () {
      if (isCg(this.picture())) {
        this.x = W / 2 + CG_SHIFT_X;
        this.y = H / 2 + CG_SHIFT_Y;
        return;
      }
      return oPos.call(this);
    };
    var oScale = Sprite_Picture.prototype.updateScale;
    Sprite_Picture.prototype.updateScale = function () {
      var p = this.picture();
      if (isCg(p) && this.bitmap && this.bitmap.width && this.bitmap.height) {
        var sx = p.scaleX() / 100;
        var sy = p.scaleY() / 100;
        var fit = Math.max(W / (this.bitmap.width * sx),
                           H / (this.bitmap.height * sy)) * CG_FACTOR;
        this.scale.x = sx * fit;
        this.scale.y = sy * fit;
        return;
      }
      return oScale.call(this);
    };
    console.info('[NM_PortStretch] CG centralizada em 640x480');
    return true;
  }
  if (!patch()) {
    var t = 0;
    var timer = setInterval(function () {
      if (patch() || ++t > 400) clearInterval(timer);
    }, 25);
  }
})();
'''


def cmd_pixel_core(www):
    """Tilemap pixel-perfect em 1:1; nao mexe no patch de sampler do core."""
    p = os.path.join(www, "js", "rmmz_core.js")
    if not os.path.isfile(p):
        print("      [PIXEL] rmmz_core.js ausente (MV?) - pulado.")
        return []
    txt, enc = ler_texto_enc(p)
    novo = txt
    feitos = []
    velho = "const ox = this.origin.x;\n    const oy = this.origin.y;"
    novo_tx = "const ox = Math.ceil(this.origin.x);\n    const oy = Math.ceil(this.origin.y);"
    if velho in novo and novo_tx not in novo:
        novo = novo.replace(velho, novo_tx, 1)
        feitos.append("Math.ceil no origin do Tilemap")
    pos = novo.find("Tilemap.prototype._createInternalTextures")
    if pos >= 0:
        fim = novo.find("\n};", pos)
        fim = len(novo) if fim < 0 else fim
        bloco = novo[pos:fim]
        if "PIXI.SCALE_MODES.LINEAR" in bloco:
            novo = novo[:pos] + bloco.replace("PIXI.SCALE_MODES.LINEAR",
                                              "PIXI.SCALE_MODES.NEAREST") + novo[fim:]
            feitos.append("SCALE_MODES.NEAREST nas texturas internas")
    if "uSampler1" in novo and "uSampler2" in novo:
        feitos.append("patch de sampler uSampler1/uSampler2 preservado")
    else:
        print("      [PIXEL] AVISO: core sem patch de sampler; preservado como veio.")
    if feitos and novo != txt:
        with open(p, "wb") as f:
            f.write(novo.encode(enc))
    for f in feitos:
        print("      [PIXEL] %s" % f)
    return feitos


def cmd_tile_celula(www, alvo="30"):
    """Redimensiona CADA celula isoladamente (48->30): sem bleed entre frames."""
    try:
        alvo = int(alvo)
    except Exception:
        alvo = 30
    sp = os.path.join(www, "data", "System.json")
    if not os.path.isfile(sp):
        print("      [TILE] System.json ausente - pulado.")
        return []
    try:
        data = json.loads(ler_texto(sp))
    except Exception:
        print("      [TILE] System.json invalido - pulado.")
        return []
    origem = int(data.get("tileSize", 48) or 48)
    if origem == alvo:
        print("      [TILE] tileSize ja e %d (nada a redimensionar)." % alvo)
        return []
    if not HAS_PIL:
        print("      [TILE] AVISO: Pillow ausente; nao foi possivel redimensionar a arte.")
        return []
    if origem <= 0 or alvo <= 0:
        print("      [TILE] AVISO: tamanhos invalidos (%d -> %d); pulado." % (origem, alvo))
        return []
    feitos = []
    for pasta in ("tilesets", "characters"):
        base = os.path.join(www, "img", pasta)
        if not os.path.isdir(base):
            continue
        for fn in sorted(os.listdir(base)):
            if not fn.lower().endswith(".png"):
                continue
            p = os.path.join(base, fn)
            try:
                im = Image.open(p).convert("RGBA")
            except Exception:
                continue
            w, h = im.size
            if w % origem or h % origem:
                continue
            saida = Image.new("RGBA", (w // origem * alvo, h // origem * alvo))
            for row in range(h // origem):
                for col in range(w // origem):
                    celula = im.crop((col * origem, row * origem,
                                      (col + 1) * origem, (row + 1) * origem))
                    celula = celula.resize((alvo, alvo), resample_lanczos())
                    saida.paste(celula, (col * alvo, row * alvo))
            try:
                saida.save(p, optimize=True)
                feitos.append(os.path.join(pasta, fn))
            except Exception as e:
                print("      [TILE] AVISO: falha ao salvar %s (%s)" % (fn, e))
    data["tileSize"] = alvo
    with open(sp, "w", encoding="utf-8", newline="") as f:
        json.dump(data, f, ensure_ascii=False, indent=2)
    print("      [TILE] tileSize %d -> %d; %d imagem(ns) redimensionada(s) por celula." %
          (origem, alvo, len(feitos)))
    return feitos


def cmd_mz_native(www, tile="30", shift="-40"):
    """Aplica a receita 7l: canvas nativo, core pixel-perfect, tile e CG."""
    if not os.path.isfile(os.path.join(www, "js", "rmmz_core.js")):
        print("      [MZ NATIVO] AVISO: nao e MZ (rmmz_core.js ausente); pulado.")
        return []
    try:
        shift = int(shift)
    except Exception:
        shift = -40
    js = JS_STRETCH
    js = js.replace("PIXI.settings.ROUND_PIXELS = true;",
                    "PIXI.settings.ROUND_PIXELS = false;")
    js = js.replace("c.style.imageRendering = 'auto';",
                    "c.style.imageRendering = _nmSmoothing ? 'auto' : 'pixelated';")
    js = js.replace("log('ATIVO v1.0 | tela esticada para '",
                    "log('ATIVO v0.4 | resolucao nativa 640x480 | tela '")
    js += JS_NATIVE_EXTRA % shift
    pdir = os.path.join(www, "js", "plugins")
    os.makedirs(pdir, exist_ok=True)
    with open(os.path.join(pdir, "NM_PortStretch.js"), "w",
              encoding="utf-8", newline="\n") as f:
        f.write(js.lstrip("\n"))
    print("      [MZ NATIVO] NM_PortStretch substituido (640x480 + CG shift=%d)." % shift)

    pjs = os.path.join(www, "js", "plugins.js")
    if os.path.isfile(pjs):
        raw, enc = ler_texto_enc(pjs)
        loc = localizar_plugins(raw)
        if loc:
            ini, fim = loc
            trecho = raw[ini + 1:fim]
            if not re.search(r'"name"\s*:\s*"NM_PortStretch"', trecho):
                ent = {"name": "NM_PortStretch", "status": True,
                       "description": "Resolucao nativa 640x480 e CG central (PortLans)",
                       "parameters": {}}
                entrada = json.dumps(ent, ensure_ascii=False, separators=(",", ":"))
                sep = ",\n" if trecho.strip() else "\n"
                with open(pjs, "wb") as f:
                    f.write((raw[:ini + 1] + "\n" + entrada + sep + raw[ini + 1:]).encode(enc))
                print("      [MZ NATIVO] NM_PortStretch registrado no plugins.js.")
        desativados = _desativar_no_plugins_js(www, ["NM_PortTileFix"], True)
        if desativados:
            print("      [MZ NATIVO] TileFix desativado (arquivo preservado).")
    cmd_pixel_core(www)
    cmd_tile_celula(www, tile)
    return ["mz_native"]


def cmd_estica(www):
    """Instala o NM_PortStretch: estica o jogo sem mudar a resolucao original."""
    pjs = os.path.join(www, "js", "plugins.js")
    if not os.path.isfile(pjs):
        print("      AVISO: plugins.js ausente; NM_PortStretch nao instalado.")
        return
    pdir = os.path.join(www, "js", "plugins")
    os.makedirs(pdir, exist_ok=True)
    with open(os.path.join(pdir, "NM_PortStretch.js"), "w", encoding="utf-8", newline="\n") as f:
        f.write(JS_STRETCH.lstrip("\n"))
    raw = open(pjs, "r", encoding="utf-8-sig").read()
    loc = localizar_plugins(raw)
    if not loc:
        print("      AVISO: lista de plugins nao localizada; NM_PortStretch nao registrado.")
        return
    ini, fim = loc
    trecho = raw[ini + 1:fim]
    if re.search(r'"name"\s*:\s*"NM_PortStretch"', trecho):
        print("      NM_PortStretch ja registrado (ok).")
        return
    ent = {"name": "NM_PortStretch", "status": True,
           "description": "Estica a tela mantendo a resolucao original do jogo", "parameters": {}}
    entrada = json.dumps(ent, ensure_ascii=False, separators=(",", ":"))
    sep = ",\n" if trecho.strip() else "\n"
    with open(pjs, "w", encoding="utf-8", newline="\n") as f:
        f.write(raw[:ini + 1] + "\n" + entrada + sep + raw[ini + 1:])
    print("      NM_PortStretch instalado: tela esticada, resolucao original mantida.")


def cmd_limpar_gamefont_css(www):
    """Remove linhas de comentario com url() no gamefont.css que travam o pmjs."""
    css_path = os.path.join(www, "fonts", "gamefont.css")
    if not os.path.isfile(css_path): return
    txt, enc = ler_texto_enc(css_path)
    novas = []
    alterou = False
    for ln in txt.splitlines():
        if "/*" in ln and "url(" in ln and "*/" in ln:
            alterou = True
            continue
        novas.append(ln)
    if alterou:
        with open(css_path, "w", encoding=enc, newline="") as f:
            f.write("\n".join(novas))
        print("      gamefont.css limpo (removeu url() comentado).")

# --------------------------------------------------------- 9. AUDIO E OTIMIZACOES
def cmd_converter_audio(www):
    audio_dir = os.path.join(www, "audio")
    if not os.path.isdir(audio_dir): return
    ffmpeg = shutil.which("ffmpeg")
    if not ffmpeg:
        print("      AVISO: ffmpeg nao encontrado. Pulei a conversao de .m4a para .ogg.")
        return
    m4as = []
    for root, _, files in os.walk(audio_dir):
        for f in files:
            if f.lower().endswith(".m4a"): m4as.append(os.path.join(root, f))
    if not m4as: return
    def conv(src):
        dst = os.path.splitext(src)[0] + ".ogg"
        try:
            subprocess.run([ffmpeg, "-y", "-i", src, "-c:a", "libvorbis", "-q:a", "5", dst], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, check=True)
            return True
        except Exception: return False
    barra = Barra(len(m4as), "m4a->ogg ")
    ok = 0
    feito = 0
    with ThreadPoolExecutor(max_workers=4) as ex:
        for sucesso in ex.map(conv, m4as):
            feito += 1
            if sucesso: ok += 1
            barra.passo(feito)
    print("      Convertidos %d/%d audios .m4a para .ogg." % (ok, len(m4as)))

def cmd_aplicar_otimizacoes(www):
    p_js = os.path.join(www, "js", "plugins.js")
    if not os.path.isfile(p_js): return
    txt, enc = ler_texto_enc(p_js)
    loc = localizar_plugins(txt)
    if not loc: return
    arr = lista_de_texto(txt[loc[0]:loc[1]+1])
    if not arr: return
    alvos = ["NM_PortOptimizer", "NM_PortSceneMemory", "NM_PortSafeBoost"]
    mudou = False
    for p in arr:
        if isinstance(p, dict) and p.get("name") in alvos and p.get("status") is not True:
            p["status"] = True
            mudou = True
    if mudou:
        novo_arr = json.dumps(arr, ensure_ascii=False, indent=2)
        txt_novo = txt[:loc[0]] + novo_arr + txt[loc[1]+1:]
        with open(p_js, "w", encoding=enc, newline="") as f: f.write(txt_novo)
        print("      Otimizadores NM_Port* ativados.")

COMANDOS = {
    "origem": cmd_origem,
    "extrair_apk": cmd_extrair_apk,
    "normalizar": cmd_normalizar,
    "webp": lambda d, j: cmd_webp(d, int(j)),
    "limpar_webp": cmd_limpar_webp,
    "pngquant": lambda d, j: cmd_pngquant(d, int(j)),
    "pacote": lambda p, n, r: cmd_pacote(p, n, r == "1"),
    "pmjs_config": lambda *args: cmd_pmjs_config(*args),
    "sistema": lambda p, e, r, f, n="0": cmd_sistema(p, e, r == "1", f == "1", n == "1"),
    "plugins": lambda *args: cmd_plugins(*args),
    "intro_assets": cmd_intro_assets,
    "intro_js": cmd_intro_js,
    "diag": cmd_diag,
    "optimizer": cmd_optimizer,
    "memoryui": cmd_memoryui,
    "scenememory": cmd_scenememory,
    "safeboost": cmd_safeboost,
    "automapper": cmd_automapper,
    "sanear_imagens": lambda d, j: cmd_sanear_imagens(d, int(j)),
    "perfil": cmd_perfil,
    "html": cmd_html,
    "jscheck": lambda w, f="1": cmd_js_syntax(w, f),
    "pixel_core": cmd_pixel_core,
    "tile_celula": lambda w, t: cmd_tile_celula(w, t),
    "mz_nativo": lambda *a: cmd_mz_native(*a),
    "estica": cmd_estica,
    "plugins_extras": cmd_plugins_extras,
    "aplicar_log": lambda *a: cmd_aplicar_log(*a),
    "atlas_spine": lambda *a: cmd_atlas_spine(*a),
    "spine_index": lambda *a: cmd_spine_index(*a),
    "spine_embed": lambda *a: cmd_spine_embed(*a),
    "spine_lazy": lambda *a: cmd_spine_lazy(*a),
    "spine_tune": lambda *a: cmd_spine_tune(*a),
    "picture_tune": lambda *a: cmd_picture_tune(*a),
    "guardian": lambda *a: cmd_guardian(*a),
    "portcompat": cmd_portcompat,
    "auditoria": cmd_auditoria,
    "converter_audio": cmd_converter_audio,
    "aplicar_otimizacoes": cmd_aplicar_otimizacoes,
    "limpar_gamefont_css": cmd_limpar_gamefont_css,
}

if __name__ == "__main__":
    if len(sys.argv) < 2 or sys.argv[1] not in COMANDOS:
        print("v3lib: comando invalido")
        sys.exit(2)
    COMANDOS[sys.argv[1]](*sys.argv[2:])

PYLIB

py() { python3 "$WORK/v3lib.py" "$@"; }

# ----------------------------------------------------------------------------
# Nome do jogo (preserva espacos/acentos/idiomas; remove o que quebra shell/FS)
# ----------------------------------------------------------------------------
limpar_nome() {
  local n
  n=$(printf '%s' "$1" | tr -d '\000-\037' | sed -e 's/[\/\\:*?"<>|$`]/_/g' \
      -e 's/^[[:space:].]*//' -e 's/[[:space:].]*$//' -e 's/[[:space:]][[:space:]]*/ /g')
  if [ -z "$n" ]; then
    n="PortRPGMaker"
  fi
  printf '%s' "$n"
}

nome_do_caminho() {
  local b
  b=$(basename -- "$1")
  case "${b,,}" in
    *.apk) b="${b%.*}" ;;
  esac
  limpar_nome "$b"
}

# ----------------------------------------------------------------------------
# [1/8] Origem
# ----------------------------------------------------------------------------
etapa1_origem() {
  local info tipo caminho
  info=$(py origem "$ENTRADA")
  tipo="${info%%$'\t'*}"
  caminho="${info#*$'\t'}"

  case "$tipo" in
    APK) NOME_LIMPO=$(nome_do_caminho "$caminho") ;;
    WWW) NOME_LIMPO=$(nome_do_caminho "$ENTRADA") ;;
    *)
      echo "ERRO: Nao encontrei APK nem estrutura RPG Maker (data/ + js/) em: $ENTRADA"
      exit 1
      ;;
  esac

  DEST_DIR="$BASE_PORTS/$NOME_LIMPO"
  GAME_WWW="$DEST_DIR/www"
  mkdir -p "$DEST_DIR/libs"

  mkdir -p "$PASTA_LOG_FERRAMENTA" 2>/dev/null || PASTA_LOG_FERRAMENTA="$BASE_PORTS/_logs"
  mkdir -p "$PASTA_LOG_FERRAMENTA"
  LOG_FILE="$PASTA_LOG_FERRAMENTA/${NOME_LIMPO}_portlans_v${PORTLANS_VERSAO}.log"
  exec > >(tee -a "$LOG_FILE") 2>&1

  echo "=================================================================="
  echo " PortLans RPGMAKER MV/MZ v$PORTLANS_VERSAO"
  echo " Uso pessoal: port de copia propria para o seu aparelho; nao distribua nem envie ao PortMaster."
  echo " Projeto: $NOME_LIMPO"
  echo " Destino: $DEST_DIR"
  echo " Log:     $LOG_FILE"
  echo "=================================================================="
  if ! python3 -c "import PIL" 2>/dev/null; then
    echo " AVISO: Pillow ausente. Rode: pkg install python-pillow  (ou: bash instalar.sh). Conversao .webp, saneamento PNG e --intro ficam limitados."
  fi

  if [ "$tipo" = "APK" ]; then
    echo "[1/8] Origem APK detectada: $caminho"
    rm -rf "$GAME_WWW"
    mkdir -p "$GAME_WWW"
    py extrair_apk "$caminho" "$GAME_WWW"
  else
    echo "[1/8] Origem pasta detectada (Windows/Linux/Android): $ENTRADA"
    local real_src real_dest
    real_src=$(cd "$caminho" && pwd)
    real_dest=$(cd "$DEST_DIR" && pwd)
    if [ "$real_src" = "$real_dest/www" ]; then
      echo "      Reprocessando pasta de destino existente: $GAME_WWW"
    else
      case "$real_dest/" in
        "$real_src"/*)
          echo "ERRO: o destino ($real_dest) esta dentro da origem ($real_src)."
          exit 1
          ;;
      esac
      rm -rf "$GAME_WWW"
      mkdir -p "$GAME_WWW"
      cp -R "$real_src/." "$GAME_WWW/"
      echo "      Copia limpa concluida a partir de: $real_src"
    fi
  fi
}

# ----------------------------------------------------------------------------
# [2/8] Normalizacao Linux e limpeza
# ----------------------------------------------------------------------------
etapa2_normalizar() {
  echo "[2/8] Normalizando pastas padrao, limpando sobras e auditando criptografia..."
  py normalizar "$GAME_WWW"

  rm -f "$GAME_WWW/cordova.js" "$GAME_WWW/cordova_plugins.js" \
        "$GAME_WWW/libEGL.dll" "$GAME_WWW/libGLESv2.dll" \
        "$GAME_WWW/ffmpegsumo.dll" "$GAME_WWW/nw.pak" "$GAME_WWW/icudtl.dat" \
        "$GAME_WWW/natives_blob.bin" "$GAME_WWW/snapshot_blob.bin" \
        "$GAME_WWW/v8_context_snapshot.bin"
  find "$GAME_WWW" -maxdepth 2 -type f \( -iname "*.exe" -o -iname "*.dll" \) -delete 2>/dev/null || true
  local sos
  sos=$(find "$GAME_WWW" -maxdepth 3 -type f -iname "*.so" 2>/dev/null | head -n 10 || true)
  if [ -n "$sos" ]; then
    echo "      AVISO: arquivos .so encontrados em www/ (NAO removidos; verifique manualmente):"
    printf '%s\n' "$sos" | sed 's/^/        /'
  fi

  local crypts
  crypts=$(find "$GAME_WWW/img" "$GAME_WWW/audio" -type f \
    \( -iname "*.rpgmvp" -o -iname "*.png_" -o -iname "*.rpgmvo" -o -iname "*.ogg_" -o -iname "*.rpgmvm" -o -iname "*.m4a_" \) \
    2>/dev/null | head -n 5 || true)
  if [ -n "$crypts" ]; then
    echo "      AVISO CRITICO: Assets criptografados detectados (ex.: $(printf '%s\n' "$crypts" | head -n 1))."
  fi
}

# ----------------------------------------------------------------------------
# [3/8] Engine
# ----------------------------------------------------------------------------
etapa3_engine() {
  ENGINE_VER="DESCONHECIDA"
  if [ -f "$GAME_WWW/js/rmmz_core.js" ]; then
    ENGINE_VER="MZ"
  elif [ -f "$GAME_WWW/js/rpg_core.js" ]; then
    ENGINE_VER="MV"
  fi
  echo "[3/8] Engine detectada: RPG Maker $ENGINE_VER"
  if [ "$ENGINE_VER" = "DESCONHECIDA" ]; then
    echo "      AVISO: rpg_core.js / rmmz_core.js nao encontrados em www/js/. O PortLans suporta apenas RPG Maker MV e MZ."
  fi
}

# ----------------------------------------------------------------------------
# ----------------------------------------------------------------------------
etapa4_webp() {
  echo "[4/8] Auditando referencias e convertendo texturas .webp -> .png..."
  local refs
  refs=$(grep -rniIoE '.{0,40}\.webp.{0,20}' "$GAME_WWW/js" "$GAME_WWW/data" 2>/dev/null | head -n 10 || true)
  if [ -n "$refs" ]; then
    echo "      AVISO: Referencias textuais a .webp encontradas em js/ ou data/:"
    printf '%s\n' "$refs" | sed 's/^/        /'
  fi

  if [ "$OPT_NO_WEBP" -eq 1 ]; then
    echo "      [--no-webp] Conversao .webp -> .png ignorada."
  elif [ -d "$GAME_WWW/img" ]; then
    py webp "$GAME_WWW/img" "${PORTLANS_JOBS:-4}"
    py limpar_webp "$GAME_WWW"
  fi

  if [ -d "$GAME_WWW/img" ]; then
    py sanear_imagens "$GAME_WWW/img" "${PORTLANS_JOBS:-4}"
  fi

  if [ "$OPT_PNGQUANT" -eq 1 ] && [ -d "$GAME_WWW/img" ]; then
    py pngquant "$GAME_WWW/img" "${PORTLANS_JOBS:-4}"
  fi

  py converter_audio "$GAME_WWW"
  py limpar_gamefont_css "$GAME_WWW"
}

# ----------------------------------------------------------------------------
# [5/8] package.json, System.json e plugins
# ----------------------------------------------------------------------------
etapa5_config() {
  local RES_ORIGINAL=0
  if [ "$OPT_NO_RES" -eq 1 ] || [ "$OPT_SEM_ESTICAR" -eq 0 ]; then RES_ORIGINAL=1; fi
  echo "[5/8] Configurando package.json, pmjs.config.json, System.json e auditando plugins (MV/MZ)..."
  py pacote "$DEST_DIR/package.json" "$NOME_LIMPO" "$RES_ORIGINAL"
  echo "      [HTML] garantindo index.html e scripts essenciais..."
  py html "$GAME_WWW" | sed 's/^/      /'
  echo "      [JS] checando sintaxe (JS truncado desativa o plugin, nao apaga)..."
  py jscheck "$GAME_WWW" "1" | sed 's/^/      /'
  local sys_file=""
  [ -f "$GAME_WWW/data/System.json" ] && sys_file="$GAME_WWW/data/System.json"
  local NATIVO=0
  if [ "$OPT_MZ_NATIVE" -eq 1 ] && [ -f "$GAME_WWW/js/rmmz_core.js" ]; then NATIVO=1; fi
  if [ "$OPT_MZ_NATIVE" -eq 1 ] && [ "$NATIVO" -eq 0 ]; then
    echo "      [MZ NATIVO] jogo nao e MZ (sem rmmz_core.js); mantendo o modo de tela normal."
  fi
  py pmjs_config "$DEST_DIR/pmjs.config.json" "$RES_ORIGINAL" "$sys_file" "$NATIVO"
  echo "      [ATLAS] checando paginas de Spine maiores que 8192px..."
  py atlas_spine "$GAME_WWW" "8192" | sed 's/^/      /'
  echo "      [SPINE] garantindo pixi-spine.js no index.html..."
  py spine_index "$GAME_WWW" | sed 's/^/      /'
  echo "      [SPINE] embutindo pixi-spine.js no pixi.js..."
  py spine_embed "$GAME_WWW" | sed 's/^/      /'
  echo "      [SPINE] carregando skeletons soba demanda..."
  py spine_lazy "$GAME_WWW" | sed 's/^/      /'
  echo "      [SPINE] otimizando update dos sprites Spine..."
  py spine_tune "$GAME_WWW" | sed 's/^/      /'
  echo "      [PICTURE] ignorando update de picture vazia..."
  py picture_tune "$GAME_WWW" | sed 's/^/      /'
  if [ -f "$GAME_WWW/data/System.json" ]; then
    py sistema "$GAME_WWW/data/System.json" "$ENGINE_VER" "$RES_ORIGINAL" "$OPT_MZ_FONT" "$NATIVO"
  else
    echo "      AVISO: data/System.json nao encontrado."
  fi
  py plugins "$GAME_WWW" "$OPT_DIAG_PLUGINS" "$OPT_KEEP_APK_PLUGINS"
  local perfil_out perfil
  perfil_out=$(py perfil "$GAME_WWW" 2>/dev/null || true)
  perfil=$(printf '%s\n' "$perfil_out" | tail -n 1)
  case "$perfil" in LEVE|MEDIO|PESADO) ;; *) perfil="MEDIO" ;; esac
  if [ -n "${PORTLANS_PERFIL:-}" ]; then perfil="$PORTLANS_PERFIL"; fi
  printf '%s\n' "$perfil_out" | sed '$d' | sed 's/^/      /'
  echo "      Perfil do jogo: $perfil"
  py optimizer "$GAME_WWW"
  if [ "$perfil" = "LEVE" ]; then
    echo "      Perfil LEVE: relatorios MemoryUI/SceneMemory dispensados (menos CPU)."
  else
    py memoryui "$GAME_WWW"
    py scenememory "$GAME_WWW"
  fi
  py safeboost "$GAME_WWW"
  py aplicar_otimizacoes "$GAME_WWW"
  if [ "$NATIVO" -eq 1 ]; then
    echo "      [MZ NATIVO] aplicando o modo 640x480 de verdade (piso sem piscar e CG enquadrada)..."
    py mz_nativo "$GAME_WWW" "$OPT_TILE" "$OPT_CG_SHIFT" | sed 's/^/      /'
  elif [ "$OPT_SEM_ESTICAR" -eq 0 ]; then
    py estica "$GAME_WWW"
  else
    echo "      [--sem-esticar] tela no tamanho definido pelo jogo/PortLans (sem esticar)."
  fi
  if [ "$OPT_NO_GUARD" -eq 1 ]; then
    echo "      [--no-guard] NM_PortGuardian nao instalado."
  else
    py guardian "$GAME_WWW" "$perfil"
  fi
  py portcompat "$GAME_WWW"
  py plugins_extras "$GAME_WWW" "$PASTA_PLUGINS_EXTRAS"
  if mkdir -p "$PASTA_PLUGINS" 2>/dev/null; then
    cp -f "$GAME_WWW/js/plugins"/NM_Port*.js "$PASTA_PLUGINS/" 2>/dev/null || true
  fi
}

# ----------------------------------------------------------------------------
# [6/8] --intro e --diag
# ----------------------------------------------------------------------------
etapa6_extras() {
  if [ "$OPT_INTRO" -eq 1 ]; then
    echo "[6/8] [--intro] Preparando abertura animada e creditos (Scene_PortLansIntro)..."
    local gif_src="$PASTA_MIDIA/intro.gif"
    local cred_src="$PASTA_MIDIA/creditos.jpg"
    local pic_dir="$GAME_WWW/img/pictures"
    local scene_file="" res frames cred

    if [ -f "$GAME_WWW/js/rmmz_scenes.js" ]; then
      scene_file="$GAME_WWW/js/rmmz_scenes.js"
    elif [ -f "$GAME_WWW/js/rpg_scenes.js" ]; then
      scene_file="$GAME_WWW/js/rpg_scenes.js"
    fi

    res=$(py intro_assets "$gif_src" "$cred_src" "$pic_dir" | tail -n 1)
    frames="${res%% *}"
    cred="${res##* }"
    if [ -n "$scene_file" ] && { [ "${frames:-0}" -gt 0 ] || [ "${cred:-0}" -gt 0 ]; }; then
      py intro_js "$scene_file" "${frames:-0}" "${cred:-0}"
    else
      echo "      AVISO: coloque intro.gif e/ou creditos.jpg em "$PASTA_MIDIA" (ou arquivo de cenas ausente); abertura pulada."
    fi
  else
    echo "[6/8] Abertura customizada nao solicitada (use --intro para ativar)."
  fi

  if [ "$OPT_DIAG" -eq 1 ]; then
    echo "      [--diag] Instalando logger leve NM_PortFix.js..."
    py diag "$GAME_WWW"
  fi
}

# ----------------------------------------------------------------------------
# [7/8] game.gptk + lancador
# ----------------------------------------------------------------------------
etapa7_lancador() {
  echo "[7/8] Gerando game.gptk e lancador $NOME_LIMPO.sh (Unix LF)..."
  cat << 'GPTKEOF' > "$DEST_DIR/game.gptk"
back = esc
start = enter
select = space
a = z
b = x
x = enter
y = esc
l1 = q
r1 = w
l2 = mouse_left
r2 = ctrl
up = up
down = down
left = left
right = right
left_analog_up = up
left_analog_down = down
left_analog_left = left
left_analog_right = right
GPTKEOF

  echo "      Gerando mapeamento automatico de controles para o jogo..."
  py automapper "$DEST_DIR" "$GAME_WWW"

  SH_FILE="$BASE_PORTS/$NOME_LIMPO.sh"
  {
    printf '#!/bin/bash\n'
    printf '# Gerado pelo PortLans v%s - port de USO PESSOAL (copia propria). Nao distribuir; nao submeter ao PortMaster.\n' "$PORTLANS_VERSAO"
    printf 'GAME_NAME=%q\n' "$NOME_LIMPO"
    # Corpo em heredoc 'SHEOF' (aspas): nenhum escape de \ ou $ e necessario.
    cat << 'SHEOF'
XDG_DATA_HOME=${XDG_DATA_HOME:-$HOME/.local/share}

if [ -d "/opt/system/Tools/PortMaster/" ]; then
  controlfolder="/opt/system/Tools/PortMaster"
elif [ -d "/opt/tools/PortMaster/" ]; then
  controlfolder="/opt/tools/PortMaster"
elif [ -d "$XDG_DATA_HOME/PortMaster/" ]; then
  controlfolder="$XDG_DATA_HOME/PortMaster"
else
  controlfolder="/roms/ports/PortMaster"
fi

source "$controlfolder/control.txt"
[ -f "${controlfolder}/mod_${CFW_NAME}.txt" ] && source "${controlfolder}/mod_${CFW_NAME}.txt"
get_controls

GAMEDIR="/$directory/ports/$GAME_NAME"
cd "$GAMEDIR" || exit 1

> "$GAMEDIR/log.txt" && exec > >(tee "$GAMEDIR/log.txt") 2>&1

js_dir="/tmp/pmjs"
$ESUDO mkdir -p "$js_dir"

desmontar_runtime() {
  if [ "$PM_CAN_MOUNT" != "N" ]; then
    $ESUDO umount "$js_dir" 2>/dev/null || true
  fi
}

# Deteccao hibrida da runtime pmjs/nwjs (Pasta do Port -> Global do PortMaster)
js_sq=""
for _cand in \
  "$GAMEDIR/libs/"{pmjs,nwjs}*.squashfs \
  "$controlfolder/libs/"{pmjs,nwjs}*.squashfs \
  "/userdata/roms/ports/PortMaster/libs/"{pmjs,nwjs}*.squashfs \
  "/roms/ports/PortMaster/libs/"{pmjs,nwjs}*.squashfs \
  "/roms2/ports/PortMaster/libs/"{pmjs,nwjs}*.squashfs \
  "/storage/roms/ports/PortMaster/libs/"{pmjs,nwjs}*.squashfs; do
  if [ -f "$_cand" ]; then
    js_sq="$_cand"
    break
  fi
done

if [ -z "$js_sq" ]; then
  echo "ERRO: Arquivo pmjs_v1.squashfs nao encontrado em $GAMEDIR/libs/ ou PortMaster/libs/."
  pm_finish 2>/dev/null || true
  exit 1
fi

echo "Runtime selecionada: $js_sq"

if [ "$PM_CAN_MOUNT" != "N" ]; then
  $ESUDO umount "$js_dir" 2>/dev/null || true
  if ! $ESUDO mount "$js_sq" "$js_dir"; then
    echo "ERRO: Falha ao montar $js_sq em $js_dir."
    pm_finish 2>/dev/null || true
    exit 1
  fi
fi

JS_BIN=$(find "$js_dir" -maxdepth 3 -name "pmjs" -type f 2>/dev/null | head -n 1)
if [ -z "$JS_BIN" ] || [ ! -x "$JS_BIN" ]; then
  echo "ERRO: Binario executavel 'pmjs' nao encontrado dentro de $js_dir."
  desmontar_runtime
  pm_finish 2>/dev/null || true
  exit 1
fi

JS_BIN_DIR=$(dirname "$JS_BIN")
export LD_LIBRARY_PATH="$JS_BIN_DIR:$js_dir:$js_dir/lib:$LD_LIBRARY_PATH"

# Otimizacoes oficiais da runtime pmjs (60 Hz + catchup suave)
export PMJS_LOGIC_HZ="${PMJS_LOGIC_HZ:-60}"
export PMJS_RENDER_HZ="${PMJS_RENDER_HZ:-60}"
export PMJS_CATCHUP_MODE="${PMJS_CATCHUP_MODE:-smooth}"

$GPTOKEYB "pmjs" -c "$GAMEDIR/game.gptk" &
pm_platform_helper "$JS_BIN"
"$JS_BIN" "$GAMEDIR"

desmontar_runtime
pm_finish 2>/dev/null || true
SHEOF
  } > "$SH_FILE"

  sed -i 's/\r$//' "$SH_FILE"
  chmod +x "$SH_FILE"
  cat > "$DEST_DIR/AVISO-USO-PESSOAL.txt" << 'AVISO'
PORT DE USO PESSOAL - gerado pelo PortLans RPGMAKER MV/MZ

Este port foi criado a partir de uma copia do jogo que o proprio usuario possui,
para rodar no dispositivo dele. NAO e um pacote para distribuicao:
  - nao publique, nao compartilhe e nao suba este port em nenhum site ou repositorio;
  - nao envie ao PortMaster nem a outro catalogo de ports;
  - o PortLans nao inclui jogos, nao remove protecoes e nao descriptografa arquivos.
Quer jogar em outro aparelho? Gere o port la, a partir da sua propria copia.
AVISO
}

# ----------------------------------------------------------------------------
# [8/8] Auditoria final
# ----------------------------------------------------------------------------
etapa8_auditoria() {
  echo "[8/8] Executando auditoria final de compatibilidade Linux / Knulli (pmjs)..."
  local total_mb
  total_mb=$(du -sm "$DEST_DIR" | awk '{print $1}')

  if bash -n "$SH_FILE" 2>/dev/null; then
    echo " [OK] Sintaxe do lancador $NOME_LIMPO.sh validada (LF + executavel)."
  else
    echo " [ERRO] Falha de sintaxe detectada em $SH_FILE!"
  fi
  if grep -q $'\r' "$SH_FILE"; then
    echo " [ERRO] Lancador contem CRLF."
  fi

  py auditoria "$DEST_DIR"

  echo " [INFO] Tamanho atual do pacote: ${total_mb} MB (recomendado < 900 MB para 1 GB RAM)."
  if [ "${total_mb:-0}" -gt 900 ]; then
    echo " [AVISO] Pacote acima de 900 MB."
  fi
  if ! ls "$DEST_DIR/libs/"{pmjs,nwjs}*.squashfs >/dev/null 2>&1; then
    echo " [LEMBRETE] Garanta pmjs_v1.squashfs (aarch64) em $DEST_DIR/libs/ ou PortMaster/libs/."
  fi
  echo " >> PRONTO: copie para a pasta ports do aparelho: \"$DEST_DIR\" e \"$BASE_PORTS/$NOME_LIMPO.sh\""
  echo " >> Se travar: copie o log.txt da pasta do jogo para \"$PASTA_CORRECAO\" e digite: correcao"
  echo " [CHECKLIST VISUAL - obrigatorio no aparelho]"
  echo "   1) Ande no mapa: o piso nao pode piscar nem abrir frestas escuras."
  echo "   2) Abra uma cena/CG: imagem centralizada, sem faixas pretas e sem cortar o rosto."
  echo "   3) Olhe o personagem andando: sem pedacos de outros quadros (frame cortado)."
  echo "   4) Toque na tela: botoes alinhados com o que aparece (resolucao/toque)."
  echo " >> Sucesso so e declarado DEPOIS do seu teste visual e do log.txt."
  echo "=================================================================="
}

# ----------------------------------------------------------------------------
# Execucao
# ----------------------------------------------------------------------------
if [ "$OPT_APLICAR_LOG" -eq 1 ] && [ -n "$ENTRADA" ]; then
  py aplicar_log "$ENTRADA" "$ENTRADA2" "${PORTLANS_JOBS:-4}" || true
  exit 0
fi
if [ "$OPT_APLICAR_LOG" -eq 1 ] || [ "$OPT_CORRIGIR" -eq 1 ]; then
  corrigir_pasta
  exit 0
fi

if [ -d "$ENTRADA" ]; then
  ENTRADA=$(cd "$ENTRADA" && pwd)
fi

etapa1_origem
etapa2_normalizar
etapa3_engine
etapa4_webp
etapa5_config
etapa6_extras
etapa7_lancador
etapa8_auditoria
