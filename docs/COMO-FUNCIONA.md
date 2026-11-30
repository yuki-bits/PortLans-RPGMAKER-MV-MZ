# Como o PortLans funciona (as 8 etapas)

Cada etapa aparece no log como `[n/8]`. Ler o log de um port é uma boa forma de aprender o processo.

1. **Origem** — Se a entrada é um APK, extrai só `assets/www/` (e recusa APKs que não são RPG Maker MV/MZ).
   Se é uma pasta, localiza a raiz do jogo (`www/` ou a pasta com `js/` e `data/`).
2. **Normalização** — Padroniza pastas, remove sobras e **audita criptografia** (apenas avisa; não descriptografa).
3. **Engine** — Detecta MV (`rpg_core.js`) ou MZ (`rmmz_core.js`). Outras engines não são suportadas.
4. **Imagens** — Converte `.webp → .png`, confere a assinatura real de cada `.png` (WebP/JPEG renomeado quebra o pmjs)
   e, opcionalmente, otimiza PNGs pesados (`--pngquant`).
5. **Configuração e plugins** — Ajusta `package.json`, `pmjs.config.json` e `System.json` (em MZ, 640×480 nativo;
   nos demais casos, conforme a opção de resolução), audita os plugins do jogo (desativa os incompatíveis),
   classifica o perfil do jogo e injeta os plugins do PortLans.
6. **Extras** — `--diag` (logger de FPS) e `--intro` (abertura própria com mídia sua em `_sistema/midia`).
7. **Controles e lançador** — Gera o mapeamento de controles (`game.gptk`) e o lançador `.sh` do port.
8. **Auditoria final** — Confere compatibilidade e confirma o Guardian ativo.

## O que muda no modo nativo (MZ)

Quando a etapa 3 detecta MZ, a etapa 5 aplica o modo nativo automaticamente. Em linguagem simples:

- o `System.json` e o `pmjs.config.json` passam a declarar 640×480, que é exatamente a tela do aparelho;
- o plugin `NM_PortStretch` deixa de esticar e trava o desenho nessa resolução;
- o `rmmz_core.js` mantém o arredondamento inteiro dos pontos do cenário (isso evita as frestas piscando);
- os tilesets e sprites são reduzidos **célula por célula**, então um quadro de animação não "sangra" no outro;
- as CG são centralizadas e enquadradas com um pequeno deslocamento para a esquerda.

Se o jogo não for MZ, nada disso é aplicado e o fluxo antigo continua. Para desligar em MZ: `--sem-mz-native`.

## Aprendizado por logs

`correcao` lê cada log da pasta 5. Plugins marcados como falha pelo carregador do pmjs ou pelo Guardian são
desativados no port **e** ficam anotados em `_sistema/plugins_bloqueados.json`. Um plugin só passa a ser bloqueado
em **todos** os ports novos quando falha em 2 jogos diferentes. A correção pronta de cada jogo vai para a pasta 6,
com relatório e passo a passo. Plugins que só dão erro (sem falha fatal) viram aviso, não são desativados.

## Plugins extras seus

Coloque arquivos `.js` em `3 - Plugins injetados/Seus plugins extras (opcional)/`. Eles são copiados e registrados
em todo port novo; plugins reconhecidamente incompatíveis com o pmjs são recusados com aviso.
