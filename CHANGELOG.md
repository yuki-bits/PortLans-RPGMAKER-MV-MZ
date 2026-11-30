# Changelog

## 0.4-beta
- **Modo MZ nativo ligado por padrão** (receita 7l aprovada no projeto de teste MZ): todo port RPG Maker MZ + pmjs já sai em 640×480 de verdade — sem esticamento fracionário 816×624 → 640×480 (causa do piso piscante), com `Math.ceil`/`NEAREST` preservados no core, `tileSize=30` redimensionado **por célula** (sem bleed entre frames) e CG centralizada com `Math.max(...)*0,9` e `CG_SHIFT_X=-40`.
- Para voltar ao jeito antigo, use **`--sem-mz-native`**. Ajustes finos: `--tile=30` e `--cg-shift=-40`. `NM_PortTileFix` é desativado no manifesto (arquivo preservado). Em MV nada muda.
- `NM_PortCompat`: polyfill de `Element.dataset` (corrige `img.dataset.imgCold/imgHot` dos controles mobile no pmjs).
- Blocklist inicial: `FixImageLoading` (override de `_renderWebGL`), `SimpleVoice` (áudio) e `Eli_MobileControls` (`dataset`) passam a sair desativados já no port; arquivos não são apagados.
- Nova checagem de sintaxe em `www/js/**/*.js` na geração do port: com `node` disponível usa `node --check`; sem ele usa balanceamento conservador de delimitadores. Plugin truncado é desativado no `plugins.js`, nunca removido.
- `index.html` tratado como peça essencial: normalização de caixa, recriação com as tags de script existentes na ordem MV/MZ quando falta, aviso de `src` inexistente e aviso de scripts injetados via DOM (que o pmjs não executa).
- Auditoria final estendida: consistência 640×480 (System ↔ pmjs), `tileSize` múltiplo das imagens, patch de CG, preservação do sampler e checagem de sintaxe.
- Checklist visual obrigatório impresso no fim do port (piso, CG, frames do sprite, alinhamento do toque). Sucesso só após confirmação do usuário.
- Correções Spine de 29/11 (embed do `pixi-spine.js`, lazy load, split de atlas, tune de update) permanecem incluídas nesta versão.
- Ajuste de usabilidade: o modo nativo deixou de ser opcional e passou a ser o padrão; README, Tutorial e "Como funciona" ganharam explicações em linguagem simples (o projeto também é uma wiki).
- Aula completa (`docs/AULA.md` e `/aula/`): 12 capítulos sobre pastas, etapas, runtime `pmjs`, plugins, tilemap, CG, controles e dicionário técnico, sem nome de título. Aviso final: a aula é viva e muda quando surgir uma rota de otimização melhor.
- O fallback de sintaxe JS usado quando não há `node` agora entende expressões regulares: um plugin com `/\{/` não é mais confundido com bloco aberto nem desativado à toa.
- `instalar.sh` também valida `bash -n` nos arquivos baixados antes de substituir os locais.

## 0.2-beta
- Novo `NM_PortStretch`: estica a tela do jogo mantendo a resolução original; ligado por padrão.
- Nova opção `--sem-esticar` (volta ao 800x600 forçado).
- Padrão agora mantém a resolução original do jogo (equivale a `--no-res` sem a opção).
- Adicionado ROADMAP.md com os critérios para a versão 1.0.
- Não testado no aparelho ainda: esticamento e toque na tela esticada.


## 0.1-beta
- Documentação: explicação de projeto hobista, guia de contribuição e aviso de que não é o jeito do PortMaster.
- Primeira versão pública do PortLans RPGMAKER MV/MZ.
- Port automático de APK/pasta (somente RPG Maker MV/MZ), pasta única `PortLans` com 6 pastas, comandos `portar`/`correcao`/`portlans`.
- Saneamento de imagens com formato errado; detecção e desativação de plugins incompatíveis.
- Plugins injetados: Guardian, Compat, Optimizer, SafeBoost, MemoryUI, SceneMemory (+ `--diag`).
- Aprendizado por logs com correção pronta por jogo.
- `instalar.sh` (instala as dependências no Termux) e `portlans --verificar` (diz o que falta).
