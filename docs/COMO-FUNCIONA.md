# Como o PortLans funciona (as 8 etapas)

Cada etapa aparece no log como `[n/8]`. Ler o log de um port é uma boa forma de aprender o processo.

1. **Origem** — Se a entrada é um APK, extrai só `assets/www/` (e recusa APKs que não são RPG Maker MV/MZ).
   Se é uma pasta, localiza a raiz do jogo (`www/` ou a pasta com `js/` e `data/`).
2. **Normalização** — Padroniza pastas, remove sobras e **audita criptografia** (apenas avisa; não descriptografa).
3. **Engine** — Detecta MV (`rpg_core.js`) ou MZ (`rmmz_core.js`). Outras engines não são suportadas.
4. **Imagens** — Converte `.webp → .png`, confere a assinatura real de cada `.png` (WebP/JPEG renomeado quebra o pmjs)
   e, opcionalmente, otimiza PNGs pesados (`--pngquant`).
5. **Configuração e plugins** — Ajusta `package.json`, `pmjs.config.json` e `System.json` (resolução 800x600),
   audita os plugins do jogo (desativa os incompatíveis), classifica o perfil do jogo e injeta os plugins do PortLans.
6. **Extras** — `--diag` (logger de FPS) e `--intro` (abertura própria com mídia sua em `_sistema/midia`).
7. **Controles e lançador** — Gera o mapeamento de controles (`game.gptk`) e o lançador `.sh` do port.
8. **Auditoria final** — Confere compatibilidade e confirma o Guardian ativo.

## Aprendizado por logs

`correcao` lê cada log da pasta 5. Plugins marcados como falha pelo carregador do pmjs ou pelo Guardian são
desativados no port **e** ficam anotados em `_sistema/plugins_bloqueados.json`. Um plugin só passa a ser bloqueado
em **todos** os ports novos quando falha em 2 jogos diferentes. A correção pronta de cada jogo vai para a pasta 6,
com relatório e passo a passo. Plugins que só dão erro (sem falha fatal) viram aviso, não são desativados.

## Plugins extras seus

Coloque arquivos `.js` em `3 - Plugins injetados/Seus plugins extras (opcional)/`. Eles são copiados e registrados
em todo port novo; plugins reconhecidamente incompatíveis com o pmjs são recusados com aviso.
