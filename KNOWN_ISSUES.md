# Bugs conhecidos

Lista de problemas já encontrados ou suspeitos. Ela é descrita pelo **tipo de jogo e de problema**, sem nomes de
jogos. Se você encontrou algo parecido, veja a seção de como relatar no final.

Legenda de status: **confirmado** (reproduzido), **em investigação** (suspeita ainda não comprovada), **contornado**
(tem solução de uso).

---

## 1. Controles de toque de celular travam a inicialização
- **Gameplay afetado:** jogos RPG Maker com plugins de toque (botões na tela) para celular.
- **Sintoma:** a tela de título não aparece; o jogo fica preso antes do menu e reinicia em loop.
- **Causa:** um plugin de controle de toque tenta criar botões que não existem no ambiente do pmjs.
- **Status:** confirmado.
- **Solução:** desative o plugin em `js/plugins.js` (`"status": false`). O aparelho usa botões físicos, então não precisa dele.

## 2. Chão com tiles em textura errada
- **Gameplay afetado:** mapas de exploração com pisos de madeira ou de detalhe fino.
- **Sintoma:** em alguns trechos, o piso aparece com desenho ou cor de outro tileset.
- **Status:** em investigação. Suspeita: como o pmjs envia texturas internas para a GPU.
- **Solução provisória:** nenhuma garantida. Relate com foto e o log.

## 3. Linhas finas piscando ao andar (tela esticada)
- **Gameplay afetado:** qualquer jogo em que o mapa tem linhas finas (piso de madeira, grades, costuras).
- **Sintoma:** quando o personagem anda, as linhas "fervem" ou piscam. Parado, a imagem fica estável.
- **Causa provável:** escala não inteira (cerca de 0,78x) com suavização ativa, no modo de tela esticada.
- **Status:** em investigação.
- **Solução provisória:** use `--sem-esticar` ou desative a suavização do `NM_PortStretch`.

## 4. Áudio `.m4a` sem conversão
- **Gameplay afetado:** jogos vindos do Android com trilha sonora em `.m4a`.
- **Sintoma:** música e efeitos não tocam.
- **Causa:** o pmjs usa `.ogg`; a conversão precisa do `ffmpeg`.
- **Status:** contornado.
- **Solução:** `pkg install ffmpeg` e rode `portar` de novo.

## 5. Texto do jogo em fallback (aviso no log)
- **Gameplay afetado:** jogos com plugins que alteram o desenho de texto.
- **Sintoma:** o log mostra `native-draw-text refused`. O texto é desenhado pelo método padrão, que pode ficar mais lento.
- **Status:** informativo. Não é um erro, a menos que o texto apareça errado.

## 6. Sobrecarga de desempenho com erro repetido
- **Gameplay afetado:** qualquer jogo com plugin que dá erro a cada quadro.
- **Sintoma:** `performance-degradation` no log com quadros perdidos de mais de 2 segundos.
- **Causa:** geralmente é consequência do erro, não do desempenho em si. Corrija o erro primeiro.
- **Status:** contornado ao corrigir o plugin.

## 7. Resolução inconsistente no log
- **Sintoma:** o log mostra duas resoluções diferentes para o mesmo jogo.
- **Status:** em investigação. Pode afetar a proporção da tela esticada.

## 8. Esticamento não confirmado no Knulli
- **Sintoma:** o toque na tela esticada pode ficar deslocado.
- **Status:** em investigação. Se acontecer, use `--sem-esticar` e relate o modelo do aparelho.

---

## 9. Override de `_renderWebGL` derruba o mapa (travado no título)
- **Gameplay afetado:** jogos MV com plugins que enrolam `Sprite.prototype._renderWebGL` (ex.: `FixImageLoading`).
- **Sintoma:** o jogo inicia, chega no mapa, mas congela com `unsupported native capability: render.render-method: Spriteset_Map._renderWebGL` no log. O Guardian reinicia o loop várias vezes e o `frameCount` fica em 0.
- **Causa:** o `Spriteset_Map` herda `_renderWebGL` de `Sprite`. Quando um plugin substitui esse método, o `pmjs` recusa a capacidade nativa de renderização.
- **Status:** confirmado e corrigido na correção por log (`correcao` desativa o único plugin culpado).
- **Solução:** rode `correcao` com o `log.txt`, ou desative o plugin em `www/js/plugins.js` (`"status": false`).

---

## 10. Cenário/personagens pretos com `render.mask` recusado
- **Gameplay afetado:** jogos MV que usam plugins de máscara de picture (ex.: `MaskPlugin`, comandos `SETMASK`).
- **Sintoma:** o jogo abre e o menu/caixas aparecem, mas os sprites e o cenário ficam pretos. No log: `[pmjs-compat] render.mask: sprite mask filter could not be encoded` e/ou `render.filter-program: filter sampler has no native image`.
- **Causa:** o renderizador nativo do `pmjs` não consegue codificar a máscara do sprite; a picture mascarada é desenhada como um bloco preto cobrindo a tela.
- **Status:** confirmado para os erros `render.mask`. A correção por log desativa o único plugin ativo que aplica máscara. Isso **não** garante, sozinho, o fim da tela preta — ver itens 12 e 13.
- **Solução:** rode `correcao` com o `log.txt`, ou desative o plugin de máscara em `www/js/plugins.js`.

## 11. `SimpleVoice` derruba o loop (`createBufferWithAnalyser`)
- **Gameplay afetado:** jogos MV com o plugin `SimpleVoice`.
- **Sintoma:** `PLUGIN PROBLEMATICO: SimpleVoice (altera AudioManager.createBufferWithAnalyser)` e `Cannot read properties of undefined (reading 'call')`; o Guardian reinicia o loop várias vezes.
- **Status:** confirmado. A correção por log já desativa plugins com o marcador `PLUGIN PROBLEMATICO`.
- **Solução:** rode `correcao` com o `log.txt`, ou desative `SimpleVoice` em `www/js/plugins.js`.

## 12. Tela preta: Guardian desativa `Sprite_Spine.updateSkeleton`
- **Gameplay afetado:** jogos MV que usam `PictureSpine` / `SU_ExpandedPictureSpine` para cenário e personagens.
- **Sintoma:** o jogo roda em ~60fps e troca de mapas, mas cenário e personagens ficam invisíveis/pretos; só menu e caixa de texto aparecem. No log: `'<modelo>' is unknown model.`, `ISOLADO: Sprite_Spine.updateSkeleton`, depois `QUARENTENA: Sprite_Spine.updateSkeleton ... desativado apos 3 falhas`.
- **Causa:** um skeleton ainda não registrado faz o plugin lançar erro. O Guardian isola o método e, após 3 falhas, substitui `Sprite_Spine.updateSkeleton` por no-op. Como todos os sprites Spine passam por ele, nenhum skeleton é criado.
- **Status:** confirmado. A correção por log detecta o padrão e patcha:
  1. `PictureSpine.js` e `SU_ExpandedPictureSpine.js`: `throw Error('... is unknown model')` → `Game_Spine.loadSkeleton(skeleton)` (sem erro recorrente).
  2. `NM_PortGuardian.js`: `Sprite_Spine.updateSkeleton`/`update` nunca viram no-op (`semQuarentena`).
- **Solução:** rode `correcao` com o `log.txt`, ou aplique os patches acima manualmente.

## 13. Imagem/fundo do jogo não aparece: atlas Spine maior que `max_texture`
- **Gameplay afetado:** jogos MV/MZ que usam `PictureSpine` com atlas de cenário maior que o limite da GPU (no RG35XX-Plus, `max_texture=8192`).
- **Sintoma:** o jogo roda saudável (`erros=0 quarentena=0 imagensVazias=0`), algumas animações aparecem, mas o fundo principal fica ausente/preto. O log mostra `preparation invalidation queued ... deferred=true` e `[pmjs-gpu] ... max_texture=8192`.
- **Causa:** uma página do atlas Spine (ex.: `電車風景・駅の背景のみ.png` com 15115×964) excede o limite de textura. O pmjs até divide imagens grandes em chunks, mas um atlas Spine precisa de todas as regiões na **mesma** textura, então as regiões além de 8192 não renderizam.
- **Status:** confirmado. A correção por log lê `max_texture=` e repacka automaticamente qualquer página excedente em páginas menores, preservando regiões, `orig`/`offset` e pixels; `pixi-spine` aceita múltiplas páginas.
- **Prevenção:** `pmjs.config.json` gerado pelo PortLans agora inclui `img/pictures/` e `img/spines/` em `losslessPrefixes`. A etapa 5 já roda o split em ports novos.
- **Validação simulada:** atlas real 15115px → 2 páginas (7062/8050), pixels idênticos; atlas sintético 9000px → 2 páginas; segunda execução não altera nada.
- **Solução:** rode `correcao` com o `log.txt`, ou rode manualmente `python3 v3lib.py atlas_spine <pasta_www> 8192`.

## 14. Sprites Spine invisíveis: `pixi-spine.js` injetado não executa no pmjs
- **Gameplay afetado:** jogos MV/MZ com `PictureSpine`/`SU_ExpandedPictureSpine` cujo `index.html` não declara `js/libs/pixi-spine.js`.
- **Sintoma:** jogo saudável, sem erros, mas nenhuma animação/fundo Spine aparece. No log: `src: 'js/libs/pixi-spine.js'` seguido de `_started: false` no dump do `document.body`.
- **Causa:** o `PictureSpine` só chama `load()` se `PIXI.spine` existir; senão cria um `<script>` via `document.body.appendChild()`. O runtime pmjs não executa scripts injetados depois do boot, então `PIXI.spine` fica undefined, os JSON de spines nunca são registrados e os `Sprite_Spine` ficam vazios — sem gerar erro.
- **Status:** confirmado. A correção por log detecta `pixi-spine.js ... _started: false` e adiciona o `<script>` estaticamente no `index.html`, após `pixi.js` e antes dos plugins.
- **Não é problema de lib/GPU:** a preparação termina `failed_files=0` e o renderizador reporta `max_texture=8192` normalmente.
- **Prevenção:** a etapa 5 do PortLans já inclui `pixi-spine.js` no `index.html` de ports novos. Correção idempotente e que preserva CRLF.
- **Solução:** rode `correcao` com o `log.txt`, ou rode manualmente `python3 v3lib.py spine_index <pasta_www>`. **Nota:** declarar no `index.html` não foi suficiente no pmjs — ver item 15.

## 15. pmjs ignora `pixi-spine.js` mesmo declarado no `index.html`
- **Gameplay afetado:** jogos com Spine no pmjs quando a lib é carregada como `<script>` externo.
- **Sintoma:** `_started: false` continua no log mesmo após adicionar o `<script>` ao `index.html`; nenhum sprite Spine aparece, sem erros.
- **Causa:** o runtime executa os scripts base (`pixi.js`, `rpg_*.js`, plugins), mas não executa `pixi-spine.js` como script extra. Não é falta de arquivo, lib do sistema, GPU ou versão do Spine (3.8.99 é compatível).
- **Status:** confirmado e **verificado no aparelho no 7º log**: `[NM_PortLansSpine] lib pronta: PIXI.spine=object` e `PictureSpine init: PIXI.spine=object`. A correção definitiva **embute o conteúdo de `pixi-spine.js` dentro de `pixi.js`**, com guard `if (!PIXI.spine)` contra dupla execução.
- **Validação:** idempotente, `node --check` OK, execução controlada definiu `PIXI.spine = object`; `correcao` aplica sozinha ao ver `_started: false`. Após a correção, `textureCache` subiu de 0 para 22/28 e o jogo avançou de `タイトル` para `OP`.
- **Solução:** rode `correcao` com o `log.txt`, ou rode `python3 v3lib.py spine_embed <pasta_www>`. Não é mais necessário copiar `index.html` nem o `pixi-spine.js` sozinho — o que importa é o `pixi.js` embutido.

---

## 16. `DevToolsManage` inunda o log com `document.head`/`document.body`
- **Gameplay afetado:** nenhum; apenas diagnose.
- **Sintoma:** `*** document head ***` / `*** document body ***` seguidos de ~230 linhas de `GenericElement` no boot.
- **Causa:** parâmetro `起動時情報出力` ativo no plugin de desenvolvedor.
- **Status:** `correcao` desativa `DevToolsManage` automaticamente ao ver esse trecho; o plugin não é necessário para o jogo.

---

## 17. Tela preta + travamento com `PictureSpine` carregando tudo no boot
- **Gameplay afetado:** jogos com vários atlases Spine grandes no pmjs.
- **Sintoma:** lib carrega (`PIXI.spine=object`), mas `fpsAprox` cai para 1–4, há paradas de 4–16 s "fora do JS", `imageRequests` alto e o mapa congela no diálogo.
- **Causa:** `"disable auto loading":"false"` faz o plugin carregar os 13 JSON e alocar todos os atlases de uma vez (~113 MP / ~450 MB de textura). No RG35XX-Plus isso esgota RAM/tempo de decode.
- **Status:** confirmado no 8º log — o usuário relatou "Apareceu"; a imagem voltou e o carregamento inicial ficou leve.
- **Solução:** rode `correcao` com o `log.txt` (detecta `PIXI.spine=object` + lentidão), ou rode `python3 v3lib.py spine_lazy <pasta_www>`. Isso muda apenas `disable auto loading` para `true`; os modelos continuam disponíveis sob demanda.

---

## 18. Lentidão depois da imagem: 100 `Sprite_Spine` e Spine recriado
- **Gameplay afetado:** jogos MV que usam `PictureSpine` com muitas pictures.
- **Sintoma:** imagem já aparece, mas `animation=25500` em 15 s, `CGI/Sprite_Picture max=793.95ms`, `Container:1595` / `SpineMesh:538`, `fpsAprox=0.2` e paradas de até 16 s.
- **Causa:** o MV cria 100 `Sprite_Picture`/`Sprite_Spine` e o `Sprite.prototype.update` percorre os filhos antes de `updateBitmap()` definir a visibilidade; além disso `Game_Spine.setSkeleton()` acrescenta `Date.now()` ao nome, então reexibir o mesmo modelo reconstruía o `PIXI.spine.Spine` e disparava o laço de catch-up de `restoreAnimation()`.
- **Status:** correção aplicada no port de teste; aguardando novo log/foto do aparelho.
- **Solução:** rode `correcao` com o `log.txt`, ou rode `python3 v3lib.py spine_tune <pasta_www>`. Não altere a resolução: a tentativa de `PIXI.settings.RESOLUTION = 0.5` no `NM_PortStretch` não reduziu o canvas (continuou 1280×720), quebrou o menu de início e foi revertida a pedido do usuário.

---

## 19. Teste reversível: ASTC nos atlas Spine em vez de RGBA lossless
- **Gameplay afetado:** tempo até os sprites Spine aparecerem no pmjs.
- **Contexto:** `pmjs.config.json` com `losslessPrefixes` inclui `img/spines/`, desligando o ASTC que o runtime já suporta. Os 19 PNG somam 69,5 MB / ~113 MP (~450 MB em RGBA); `img/pictures/` tem só 9,6 MB.
- **Pré-condição:** os atlas foram divididos e nenhuma página passa de 8192 px (`max_texture` do Mali-G31). Essa era a causa antiga de imagem sumindo.
- **Status:** **teste encerrado sem ganho (11º log)**. `PARADA` subiu de 74% para 96%, maior parada de 7,2 s para 9,9 s. Além disso, ambos os logs mostram `using completed asset preparation catalog`, então o runtime reaproveitou o catálogo e não há evidência de que o ASTC tenha sido aplicado. **Não é correção.**
- **Ação:** restaurar `pmjs.config.json.ORIGINAL` na raiz do jogo. Não há outra mudança segura por plugin: o limite é externo ao JS (carga/upload de textura em GPU de entrada) e o usuário vetou mudanças visuais/de resolução.

---

## 20. Diagnóstico de texturas (somente log) para paradas longas
- **Gameplay afetado:** nenhum; ferramenta de diagnóstico para o gargalo de carga/upload de texturas.
- **Quando usar:** quando o log mostra `PARADA de ... sem atualizar o mapa` com `SEM MARGEM POR PLUGIN`, sem erros, e é preciso saber qual imagem está sendo decodificada/enviada à GPU.
- **O que faz:** registra `NOVA`, `PRONTA` (dimensões/MP/tempo), `UPLOAD`, `DISPOSE` e `REUPLOAD` de texturas PIXI > 1 MP, com timestamp. Não altera resolução, visual, animação, toque nem dados do jogo.
- **Status:** v1.2 embutida no final do `plugins.js` (um único arquivo para copiar), pronta em `6 - Correcoes prontas (pegue aqui, por jogo)/projeto de teste MV - LOG de textura/`. Aguardando novo log do aparelho.
- **Armadilha descoberta (12º log):** criar um arquivo de plugin NOVO não funciona no pmjs — o `vfs-index` ficou com 599 caminhos, o plugin falhou em carregar e o jogo não iniciou (`frames=0`). Codigo novo precisa ser embutido em arquivo já existente.
- **13º log:** o jogo abriu e não teve erro de JS, mas nenhuma linha do diagnóstico apareceu: o `NM_PortOptimizer.js` modificado não tinha sido copiado (somente o `plugins.js` foi). Por isso o bloco foi movido para o próprio `plugins.js`.
- **Validação:** `node --check` no optimizador e no `plugins.js`; bloco extraído e simulado com PIXI/Graphics mockados cobriu `NOVA → PRONTA → UPLOAD → DISPOSE → REUPLOAD` sem erro.
- **Como desativar:** copiar de volta qualquer `plugins.js.bak_*`; nenhum arquivo precisa ser apagado.
- **Critério de encerramento:** se o próximo log não mostrar `ATIVO v1.1 (embutido)`, encerrar o diagnóstico sem novas alterações.

---

## 21. pmjs não carrega arquivos de plugin criados depois do port
- **Gameplay afetado:** boot nem chega a iniciar (`frames=0`) se um plugin novo for adicionado ao `plugins.js`.
- **Sintoma:** `guest plugins: ... 1 FAILED`, `NM_PortTextureLog failed (failed during setup)`, `Failed to load: js/plugins/<novo>.js`, `ALERTA: o loop do jogo nao iniciou em 30s (frames=0)`.
- **Causa:** o runtime monta um `vfs-index` fechado (neste jogo, 599 caminhos). Arquivos novos não entram nesse índice, mesmo existindo no cartão.
- **Status:** confirmado no 12º log; o índice tinha exatamente o mesmo número de caminhos do log anterior.
- **Regra:** nunca resolver com arquivo novo. Embutir o código em um arquivo que já era carregado (`pixi.js`, `NM_PortOptimizer.js`, etc.) e deixar o `plugins.js` sem a entrada nova.
- **Solução:** restaurar o `plugins.js` sem a entrada e mover o código para um plugin já indexado.

---

## 22. Barreira de desempenho (encerramento em 29/11/2026)
- **Gameplay afetado:** travadas de 1 a 10 s no mapa principal; imagem e menu continuam intactos.
- **Evidência:** 13 logs; `SEM MARGEM POR PLUGIN` em 74–96% do tempo, `folga_js=0%` nos picos, parada máxima de 9903 ms, CPU 100–134%, RAM com folga, GPU Mali-G31, ~450 MB de atlas Spine.
- **Status:** ENCERRADO por decisão do usuário (uso pessoal). Port deixado estável, sem código de diagnóstico.
- **Aviso completo:** `0 - 🟨 Correcoes de IA (documentacao)/AVISO-BARREIRA-DESEMPENHO.txt`.
- **Para ir além:** (A) mexer nos assets Spine com perda visual — ganho estimado de 3–4× no tempo de textura, específico do jogo de teste, requer backup e teste visual; ou (B) reescrever o jogo em outra engine — não é recompilar o MV (runtime é JS), custo altíssimo e a GPU continua sendo o limite.
- **Não repetir:** resolução interna 0.5 (quebrou o menu) nem plugin novo (pmjs não indexa arquivos criados depois do port).

---

## 23. Sprite Spine some por quarentena do Guardian (confirmado em 2 jogos)
- **Gameplay afetado:** sprites/cenário Spine desaparecem ou congelam; às vezes o loop reinicia.
- **Sintoma no log:** `'<modelo>' is unknown model` seguido de `ISOLADO: Sprite_Spine.updateSkeleton`, `LOOP REINICIADO`, `QUARENTENA: Sprite_Spine.updateSkeleton ... desativado apos 3 falhas` e `SAUDE=ATENCAO(corrigido) ... quarentena=1`.
- **Causa:** um skeleton ainda não registrado faz o plugin (`PictureSpine` ou `SU_ExpandedPictureSpine`) lançar `throw`; o Guardian isola o método e, após 3 falhas, vira no-op — todos os sprites Spine param.
- **Status:** correção automática no `portlans.sh` (`corrigir_spine_unknown_model`) e aplicada em dois projetos de teste MV. Aguardando confirmação no aparelho para projeto de teste MV.
- **Correção:** trocar o `throw` por `Game_Spine.loadSkeleton(skeleton)`, impedir quarentena de `Sprite_Spine.updateSkeleton/update` no Guardian, garantir `pixi-spine.js` carregado (com guard anti-duplicata) e otimizar `PictureSpine.update`.
- **Não confundir com desempenho:** neste caso o otimizador concluiu `LISO 100%`; a lentidão percebida vinha dos sprites ausentes e de avisos `EIO fsync` do microSD.

### 23b. SU_ExpandedPictureSpine recria o modelo e trava (projeto de teste MV, log 3)
- **Sintoma:** sprites já voltam (`erros=0 quarentena=0`), mas o jogo trava com personagens animados: `Container:1517`, `SpineMesh:475`, `SpineSprite:304`, `CGI/Sprite_Picture max=305.91ms`, `PARADA de 13272 ms`, `fpsAprox=0.6`.
- **Causa:** `SU_ExpandedPictureSpine.js` sobrescreve `Sprite_Spine.prototype.updateSkeleton` **depois** do `PictureSpine.js`. O patch de reaproveitamento só no PictureSpine não valia: cada `setSkeleton()` troca o sufixo de tempo e o SU plugin reconstruía o `PIXI.spine.Spine`.
- **Status:** `otimizar_spine_update()` agora patcha os dois plugins. Aplicado em projeto de teste MV; aguardando confirmação.
- **Atenção:** o otimizador disse "margem em eventos, não em sprites" (mediu `sprites=10`/frame), mas a evidência direta (`304 SpineSprite`, pico de 305 ms em `CGI/Sprite_Picture`) prevalece.

### 23c. CPU main em 98-99% por Sprite_Picture vazio (projeto de teste MV, log 4)
- **Sintoma:** sem quarentena e sem paradas longas, mas `mainPercent=98-99%`, `VEREDITO cat=JS`, `sprites=30-33ms/frame`, `folga_js=0%`, `animation=33000` em 15 s, FPS 22-34.
- **Causa:** MV cria 100 `Sprite_Picture` e roda `update` em todos por frame, mesmo com ~90 vazios (~2200 updates/s). O custo médio de 0,24 ms cada soma mais da metade do frame. `externo_ms=10-12` mostra que GPU/render não era o gargalo.
- **Status:** correção aplicada em projeto de teste MV (`NM_PortOptimizer.js` + `picture_tune` no script). Aguardando confirmação.
- **Correção:** proxy em `Sprite_Picture.prototype.update` que retorna cedo só depois de o sprite ter sido limpo uma vez (`__nmEmptyClean`, sem bitmap e invisível). O primeiro update após remover a picture continua completo para não deixar Spine fantasma. Visual, câmera e resolução intactos.
- **Barreira restante:** se ainda houver `folga_js=0%`, o custo são os ~475 `SpineMesh`/302 `SpineSprite` ainda vivos; reduzi-los mudaria a quantidade de animação na tela e exige autorização explícita.

### 23d. Teste 30 FPS (experimental, separado do port estável)
- **Por que não é simples:** MV usa `SceneManager._deltaTime = 1/60`. Mudar para `1/30` faria `wait()` e contadores em frames durarem o dobro; compensar todos os sistemas não é seguro.
- **Teste autorizado:** manter lógica em 60 Hz e atualizar `Sprite_Picture`/Spine apenas em 30 Hz (`Graphics.frameCount & 1`). Diálogos, eventos, câmera, toque e resolução continuam iguais; só a animação de picture/Spine passa a 30 quadros/s.
- **Onde:** `7b - 🟨 TESTE 30 FPS - projeto de teste MV/` com `ProjetoTesteMV_TESTE30.zip`. Não foi aplicado no port estável nem no `portlans.sh`.
- **Reversão:** copiar o zip da pasta `7 - 🟨 PRONTO PARA COPIAR - projeto de teste MV` e extrair substituindo.
- **Sinal no log:** `[NM_PortOptimizer] TESTE 30 FPS nos sprites (logica permanece 60 Hz)`.
- **Status:** **REPROVADO** no log 5. Reduziu o custo JS (`folga_js` 17–51%, veredito `EXTERNO`), mas não removeu as paradas de 10–13 s no comando 222 e deixou a animação visivelmente mais travada. Não aplicar no port estável nem no script. Pasta marcada como REPROVADO; usar a pasta 7.
- **Paradas restantes:** `PARADA de 9764/13062/10347 ms | evento=2 cmd=222`, classificadas pelo otimizador como `limite fora do JS`. Já existiam antes do teste 30; sem evidência para alterar evento/máscara sem mudar o jogo.

### 23e. Teste sprites lazy (autorizado, separado do estável)
- **Autorização do usuário:** pode mexer nos sprites para otimizar, mas os sprites precisam continuar saindo no lugar certo.
- **Onde:** `7c - 🟨 TESTE SPRITES LAZY - projeto de teste MV/` com `ProjetoTesteMV_TESTE_LAZY.zip` (9 arquivos, inclui `plugins.js`). Não aplicado ao port estável nem ao `portlans.sh`.
- **Mudanças:** `PictureSpine disable auto loading=true` (skeletons sob demanda) e `Sprite_Spine` criado só quando `picture._spine` existe (em vez de 100 fixos). O filho usa o mesmo `_pictureId` e o mesmo `addChild`, então a posição não muda.
- **Objetivo:** reduzir `Sprite_Spine:100` e o baseline `Container:1517 / SpineMesh:475 / SpineSprite:302`.
- **Reversão:** copiar o zip da pasta 7 e substituir.
- **Status:** log 6 mostrou melhora inicial, mas o baseline final voltou a `Container:1517 / SpineMesh:475 / SpineSprite:301`; `folga_js=0%` e `cat=JS` retornaram. Usuário relatou "desempenho pouco melhor, animação nada fluida". **Não incorporado.**

### 23f. Animação reiniciando no meio (comando `S_setAnimation` repetido)
- **Sintoma:** a personagem chega a um ponto da animação e volta ao início, ficando nesse ciclo. Log 6 confirmou vários `S_setAnimation` seguidos (`[x4]`, `[x8]`, `[x2]`...), mas os mesmos comandos já existiam nos logs estáveis 3/4/5 — não foram criados pelos testes.
- **Causa provável:** `SU_ExpandedPictureSpine.js` chama `spine.setAnimation(..., "continue", true)`; com `interrupt=true`, o Spine é reiniciado. O próprio plugin já tinha um guard para ignorar comando idêntico repetido, mas ele estava comentado.
- **Teste:** `7d - 🟨 TESTE ANIMACAO SEM REINICIO - projeto de teste MV/` com `ProjetoTesteMV_TESTE_ANIM.zip` (9 arquivos; inclui `plugins.js` para limpar o teste lazy). Ativa somente o guard de comando **idêntico e consecutivo**; comandos diferentes seguem normais. Sem mudar resolução, estica, câmera, toque, máscara ou posição dos sprites.
- **Sinal no log:** `ANIM skip redundante (S_setAnimation repetido)` uma vez.
- **Reversão:** copiar o zip da pasta 7 e substituir.
- **Status:** incorporado ao `MODO DESEMPENHO` (item 23g) após o usuário autorizar "mexer em tudo".
- **Observação:** o usuário achou que a resolução seria alterada, mas antes ele havia pedido expressamente para não alterá-la. O log não mostra GPU como gargalo principal (`externo_ms=11–13`).

### 23g. Modo desempenho (autorização total do usuário)
- **Decisão do usuário:** "Pode mexer em tudo" — resolução e sprites liberados.
- **Onde:** `7e - 🟨 MODO DESEMPENHO - projeto de teste MV/` com `ProjetoTesteMV_MODO_DESEMPENHO.zip` (9 arquivos). Não aplicado ao port estável nem ao `portlans.sh`.
- **Escolha do usuário:** "640×480 exato" — resolução lógica igual à tela, sem achatamento de 16:9 para 4:3.
- **Mudanças:** `Community_Basic` de 1280×720 para 640×480 (4:3 exato); guard anti-restart do item 23f; `Sprite_Spine.update` ignora picture ausente ou `opacity<=0`.
- **Risco:** pictures com coordenada fixa podem sair do lugar em 640×480. Se isso acontecer, reverter e tentar 960×540 (estica, menos risco de layout) ou voltar ao estável.
- **Sinais no log:** `ready size=640x480`, `ANIM skip redundante`, menos `sprites` por frame.
- **Reversão:** copiar o zip da pasta 7 e substituir.
- **Status:** **REPROVADO** no aparelho. Usuário: "distorceu tudo e a tela saiu pra fora, impossível". A resolução 640×480 quebrou o layout/canvas. Reverter com o zip da pasta 7. Não aplicar.

### 23h. Imagens leves (PNG recomprimido, sem mudar formato)
- **Pedido do usuário:** trocar PNG por algo mais leve que facilitasse a leitura.
- **Por que não WebP/JPG:** o pmjs usa decoder `libpng-1.6.43-rgba8-color-v2` e o PortLans converte WebP→PNG e valida a assinatura; WebP/JPEG renomeado quebra o carregamento.
- **Contexto:** o `prepare` já converte PNG→ASTC (`images-v24-auto-texture-chunks-astcenc4.7`), então a GPU já não usa RGBA8 cru. O ganho possível é no tamanho do arquivo de entrada.
- **Teste:** `7f - 🟨 TESTE IMAGENS LEVES - projeto de teste MV/` com `ProjetoTesteMV_IMAGENS_LEVES.zip` (28 PNGs de `img/spines`). `pngquant --quality=90-100 --speed 3 --skip-if-larger`: 64,92 MB → 32,63 MB (economia de 32,29 MB). Nomes, dimensões e assinatura PNG preservados; `.atlas`/`.json` intactos.
- **Risco:** leve perda de nuances de cor na paleta. Pode haver algum banding.
- **Status:** não testado — usuário encerrou o trabalho neste port antes de testar.

### Encerramento do projeto de teste MV (decisão final do usuário)
- **Usuário:** "Dá não, desisti desse jogo... pelo menos a correção gráfica fez da imagem... os sprites gigantes. Pelo menos o que a gente fez foi da imagem."
- **Decisão:** encerrar. Não aplicar mais nada neste port; não insistir em desempenho.
- **Estado que deve ficar no aparelho:** port com `Community_Basic` 1280×720 (estável). As pastas `7` a `7f` e todos os `.zip` foram removidos pelo usuário ao desistir; referências a elas são históricas.
- **Zoom/sprites gigantes:** veio do teste `7e` (640×480 com pictures autoradas para 1280×720) — mais um motivo para não usá-lo. Se persistir após a reversão, é só esse teste ainda aplicado.
- **O que deu certo e fica:** correções gráficas/Spine (imagem aparece, Spine reaproveitado, `pixi-spine` carregado, picture vazia ignorada, sprite não some).
- **O que não deu:** fluidez. Barreira de hardware/assets; sem ganho real com 30 FPS, sprites lazy, resolução menor ou compressão de imagem.

---

## Projeto de teste MV (teste A)

### 24. Boot preso em Scene_Boot (plugin truncado + dataset ausente)
- **Log:** `20261129_ProjetoTesteMV_log1_syntax_error_elimobilecontrols.txt` (29/11). MV 1.6.1, 816×624 esticado para 640×480, startup 51 s, cache de imagem saudável (773, 0 falhas), sem `EIO fsync`.
- **Falha 1:** `PictureCallCommon.js:270` — `SyntaxError: Unexpected end of input`. O arquivo do próprio APK já vinha com 10.180 bytes e terminava em `throw new E` (código de runtime pmjs dentro do plugin, em vez do plugin original).
- **Falha 2:** `Eli_MobileControls` — `Cannot set properties of undefined (setting 'imgCold')` por quadro; o plugin usa `img.dataset.imgCold/imgHot` e o DOM do pmjs não fornece `dataset`. Watchdog reiniciou o loop 5 vezes; jogo ficou em `Scene_Boot`, `frameCount=0`, `textureCache=0`.
- **HTML/essenciais:** conferido — `index.html`, `pixi.js`, `pixi-tilemap.js`, `pixi-picture.js`, `fpsmeter.js`, `lz-string.js`, `iphone-inline-video.browser.js`, todos os `rpg_*.js`, `plugins.js`, `main.js`, 21 JSON e `img/system` presentes. `pixi-spine.js` falta mas não é carregado; `rpg_window.js` (singular) falta mas o jogo é MZ e usa `rpg_windows.js`.
- **Correção:** `7 - 🟨 PRONTO PARA COPIAR - projeto de teste MV/` com `ProjetoTesteMV_CORRECAO.zip` (2 arquivos): restaura `PictureCallCommon.js` completo (53.013 bytes, Triacontane v1.14.4) e adiciona polyfill de `dataset` em `NM_PortCompat.js`. Sem apagar plugins, sem mexer em resolução/câmera/toque/save.
- **Por que descartar o código injetado:** o único plugin que usa `PMJS.config`/`PMJS_RUNTIME_ENGINE` é `PKD_VPlayer.js`, que não está no `plugins.js`.
- **Status:** correção do LOG 1 aplicada e confirmada pelo LOG 2; nova falha abaixo.

### 24b. Override de render derruba o loop em Scene_Splash (LOG 2)
- **Log:** `20261129_ProjetoTesteMV_log2_render_method_override.txt` (29/11). Boot nativo íntegro, `ready size=816x624`, startup 15,7 s, 27/31 plugins carregados, `0 FAILED`, `BOOT OK` em `Scene_Splash` após 3,3 s, `imagensVazias=0`, sem `EIO/fsync`.
- **Novo erro:** `unsupported native capability: render.render-method: Sprite._renderWebGL` (com `WARN [pmjs-compat] render.render-method: Sprite._renderWebGL`). Guardian capturou 22 erros e reiniciou o loop 21 vezes; preso em `Scene_Splash`, `frameCount=1`, `textureCache=0`, `imageLoad` 56→0, fps 2,7→0,4.
- **Causa confirmada por código:** `FixImageLoading.js` substitui `Sprite.prototype._renderWebGL` (linhas 51-66) e `_renderCanvas` (43-49). O runtime pmjs não aceita o override e lança a exceção ao entrar na cena. `NM_PortCompat.js` apenas detecta e loga “mantido intacto por seguranca” — não é o culpado. Nenhum outro plugin modifica `_renderWebGL`.
- **Correção:** `7b - 🟨 PRONTO PARA COPIAR - projeto de teste MV - LOG 2/` com `ProjetoTesteMV_CORRECAO_LOG2.zip` (3 arquivos): `plugins.js` com as DUAS entradas `FixImageLoading` (índices 11 e 18) em `status:false` (arquivo não apagado), mais `PictureCallCommon.js` completo e `NM_PortCompat.js` com polyfill de `dataset` do LOG 1. ZIP autocontido; sem mexer em resolução/câmera/toque/save.
- **Efeito colateral esperado:** plugin anti-flicker desativado; pode haver leve piscar ao trocar imagem, mas sem travamento.
- **Status:** **resolvido e encerrado (29/11)** — usuário confirmou: “pegou tudo sem bugs, tela cheia e tudo direito”. Zip `7b` aplicado com sucesso; sem novos relatos de erro.

---

## projeto de teste MZ

### 25. Log saudável — sem falha para corrigir (27/11)
- **Log:** `20261127_ProjetoTesteMZ_log1_mz181_saudavel.txt`. MZ 1.8.1 (`rmmz_core.js`/`rmmz_managers.js` v1.8.1), startup 17,2 s, `BOOT OK` em `Scene_Title` após 2,3 s. Sem `Community_Basic`; `System.json`/`pmjs.config.json` declaram 1200×675, mas o stretch entrega `ready size=816x624` → 640×480. `node --check` OK nos 8 `NM_Port*.js`.
- **Estado:** `SAUDE=SAUDAVEL` em `Scene_Map` (mapa inicial); 0 erros, 0 recuperados, 0 quarentena, 0 imagens vazias, 0 reinícios; `fpsMapa~41`; 1 frame isolado de 477 ms em 265 amostrados (média 21,8 ms); `Terminated` normal. Sem `EIO/fsync`, sem exceção; avisos vorbis `discarded samples` são inofensivos.
- **Plugins:** 13 no manifesto, 6 ativos. Desativados: `ASCustomTitleScene`, `ASCustomMainMenuScene`, `AltMenuScreen`, `NM_PortOptimizer`, `NM_PortMemoryUI`, `NM_PortSceneMemory`, `NM_PortSafeBoost`.
- **Interpretação:** o `otimizacao=RECOMENDADA` do Guardian vem só dos picos de CPU (~83–87% main) e dos 41 fps, não de uma falha. `plugins.js.bak_full` tem os 4 plugins NM de otimização ativos; `plugins.js.bak_smooth` os mantém desativados. Nenhuma alteração aplicada: aguardando o usuário dizer se quer reativar a otimização ou se o jogo está bom assim.

### 26. Frestas do piso piscam ao andar para os lados
- **Sintoma (visual, relatado pelo usuário):** no mapa inicial, ao mover para esquerda/direita, as frestas do piso se deslocam e piscam rápido.
- **Causa:** `PIXI.settings.ROUND_PIXELS=true` em dois lugares — `NM_PortTileFix.js` (com hook em `Graphics._createRenderer` → `renderer.roundPixels=true`) e no bloco legado do `NM_PortStretch.js`. O arredondamento faz o tilemap saltar de 1 px conforme a câmera rola em subpixel. Log anterior era saudável (0 erros): é artefato visual, não travamento.
- **Correção:** `7c - 🟨 PRONTO PARA COPIAR - projeto de teste MZ - PISO/` com `ProjetoTesteMZ_CORRECAO_PISO.zip` (2 arquivos): `NM_PortTileFix` em `status:false` (arquivo mantido) e `NM_PortStretch.js` com `ROUND_PIXELS=false`. Tela cheia e toque intactos; sem mexer em resolução/câmera/save/mapa.
- **Status:** pacote `7c` aplicado sem melhoria (“Adiantou de nada”); pacote `7d` (`ProjetoTesteMZ_CORRECAO_PISO2.zip`) também sem melhoria (“Continua ainda”) — log `20261129_ProjetoTesteMZ_log2_piso2_ainda_pisca.txt` confirma `smoothing=on`, 5 loaded/8 disabled, `SAUDE=SAUDAVEL`, 0 erros. **Causa real:** `Tilemap.Renderer._createInternalTextures` em `rmmz_core.js` fixa `scaleMode = NEAREST` nas texturas internas 2048×2048; o tilemap nunca obedeceu ao `PIXI.settings.SCALE_MODE` do Stretch.
- **Correção 3 (`7e`):** `ProjetoTesteMZ_CORRECAO_PISO3.zip` (3 arquivos). Mantém o estado do `7d` e muda `baseTexture.scaleMode` de `NEAREST` para `LINEAR` em `_createInternalTextures`. Sem melhoria (log `20261129_ProjetoTesteMZ_log3_piso3_ainda_pisca.txt`, `smoothing=on`, 0 erros).
- **Esclarecimento do usuário:** parado fica normal; só pisca **ao andar**; o que pisca são as **linhas escuras entre tiles**; só no mapa inicial.
- **Correção 4 (`7f`):** `ProjetoTesteMZ_CORRECAO_PISO4.zip`. Removeu `Math.ceil` em `updateTransform`. Não resolveu (a auditoria mostrou que o problema é a reamostragem 816×624 → 640×480, não o arredondamento).
- **Causa raiz (auditoria somente leitura):** as linhas escuras são reais no PNG do tileset (1 px a cada 3 px); o `NM_PortStretch` estica o canvas de 816×624 para 640×480 com fator fracionário e não uniforme (0,7843 X / 0,7692 Y). Plugins ativos e eventos paralelos foram descartados.
- **Correção 5 (`7g`):** `7g - 🟨 PRONTO PARA COPIAR - projeto de teste MZ - PISO 5 NATIVO/` com `ProjetoTesteMZ_CORRECAO_PISO5_NATIVE.zip` (5 arquivos). Usuário escolheu **resolução nativa 640×480** (aceita ver menos mapa: ~13×10 tiles). `System.json` e `pmjs.config.json` passam a 640×480; `NM_PortStretch.js` trava `Graphics.resize()` em 640×480 e ajusta `boxWidth=632`/`boxHeight=472`; `rmmz_core.js` volta a `Math.ceil` + `NEAREST` (pixel-perfect 1:1), sampler preservado. `plugins.js` segue com 5 ativas e TileFix desativado. **Confirmado pelo usuário:** piso parou de piscar. Ressalva: muito zoom (13×10 tiles).
- **Zoom out (`7h`):** `7h - 🟨 PRONTO PARA COPIAR - projeto de teste MZ - ZOOM OUT/` com `ProjetoTesteMZ_CORRECAO_ZOOMOUT.zip` (20 arquivos). Para afastar a câmera sem reintroduzir reamostragem, `tileSize` passa de 48 para 36 (3/4 exato) e a arte é redimensionada uma única vez: 7 tilesets usados no único mapa (mapa inicial) e 8 sprites de personagem (576×384 → 432×288). Continua 640×480 nativo; visão volta a ~17,8×13,3 tiles. **Falhou:** LANCZOS na imagem inteira misturou células vizinhas (frames cortados), e as CGs (306 PNGs 1920×1080, escala 63%, âncora no canto) ficaram grandes/descentralizadas em 640×480.
- **Zoom out 2 (`7i`):** `7i - 🟨 PRONTO PARA COPIAR - projeto de teste MZ - ZOOM OUT 2/` com `ProjetoTesteMZ_CORRECAO_ZOOMOUT2.zip`. Cada célula 48×48 é redimensionada isoladamente para 30×30 (sem bleed), sprites 576×384 → 360×240, tilesets em múltiplos exatos de 30. `tileSize=30` → 21,3×16 tiles. `NM_PortStretch.js` centraliza CGs (`a/`, `cg/`) e ajusta a escala para caber em 640×480; `A black` (fade) fora da regra. **Aprovado pelo usuário:** distância boa e imagens centralizadas; pediu só a CG maior.
- **CG tela cheia (`7j`):** `7j - 🟨 PRONTO PARA COPIAR - projeto de teste MZ - CG TELA CHEIA/` com `ProjetoTesteMZ_CORRECAO_CG_TELA_CHEIA.zip`. Troca o cálculo da CG de `Math.min` (fit, 640×360 com faixas pretas) para `Math.max` (cover, altura 480 / largura ~853, centrada, laterais cortadas pelo canvas). Resto idêntico ao `7i`. Usuário pediu para puxar a CG ao centro e reduzir só um pouco.
- **CG centro (`7k`):** `7k - 🟨 PRONTO PARA COPIAR - projeto de teste MZ - CG CENTRO/` com `ProjetoTesteMZ_CORRECAO_CG_CENTRO.zip`. Mesmo cover do `7j`, multiplicado por `0,9`: CG 1920×1080 → ~768×432, centrada em (320,240), com ~24 px de margem vertical. Usuário pediu para puxar mais à esquerda um pouco.
- **CG ajuste (`7l`):** `7l - 🟨 PRONTO PARA COPIAR - projeto de teste MZ - CG AJUSTE/` com `ProjetoTesteMZ_CORRECAO_CG_AJUSTE.zip`. Ajuste fino: `CG_SHIFT_X=-40`, `CG_SHIFT_Y=0` aplicados à posição da CG (280,240). Tamanho igual ao `7k`. **APROVADO pelo usuário em 30/11:** "Pronto ficou perfeito". Configuração final: `7l`. Receita reutilizável salva em `0 - 🟨 Correcoes de IA (documentacao)/RECEITA-MZ-PMJS-PISO-PISCANTE.txt` — aplicável somente a ports RPG Maker MZ via pmjs em tela 640×480 com `NM_PortStretch`; não se aplica a MV, a ports sem pmjs nem a outras resoluções.

---

## 27. Prevenção automática destes bugs na v0.4-beta
- **Modo `--mz-native` agora é o padrão em MZ:** aplica de fábrica a receita `7l` aprovada (640×480 nativo, `tileSize=30` por célula, CG centralizada com `CG_FACTOR=0,9` e `CG_SHIFT_X=-40`, `NM_PortTileFix` desativado). Vale só para MZ + pmjs em tela 640×480; `--tile=` e `--cg-shift=` ajustam os valores e `--sem-mz-native` desliga. Em MV nada muda.
- **`index.html` essencial:** recriado quando falta, com as tags de script que existem na ordem MV/MZ; aviso de `src` ausente e de script injetado via DOM (o pmjs não executa).
- **`Element.dataset`:** polyfill no `NM_PortCompat` — evita o erro por quadro do `Eli_MobileControls`.
- **Blocklist antecipada:** `FixImageLoading`, `SimpleVoice` e `Eli_MobileControls` saem com `"status":false` (arquivos preservados), sem precisar rodar `correcao` depois.
- **JS truncado:** checagem de sintaxe na geração do port (`node --check` ou fallback de delimitadores); plugin quebrado é desativado no manifesto, nunca apagado.
- **Validação:** `bash -n`, `py_compile` da lib embeddada, teste funcional numa cópia de um projeto de teste MZ (tileSize 48→30, 40 imagens por célula, 640×480 consistente, `node --check` do plugin), teste de blocklist (inclui duplicatas), HTML recriado e JS truncado desativado.
- **Atenção:** o enquadramento da CG usa o padrão `^(a|cg)/` do jogo de teste; em outro MZ pode ser preciso ajustar o padrão. Confirmação visual continua sendo do usuário.

## 28. Ajustes finais da v0.4-beta (usabilidade e wiki)
- **Padrão corrigido:** o modo nativo MZ era opcional; agora vem ligado. Quem roda só `portar` já recebe a correção. `--sem-mz-native` continua disponível para quem precisar voltar atrás.
- **Documentação:** README, Tutorial e "Como funciona" explicam o modo nativo com analogias simples (grade de 640×480 pontinhos, quadradinhos do cenário, CG enquadrada), mantendo o tom de wiki de leigo para leigo.
- **Falso positivo no JS:** o checador sem `node` tratava `/\{/` como bloco aberto e podia desativar um plugin válido. Agora ele reconhece expressões regulares, além de strings, comentários e templates.
- **Instalador:** validação `bash -n` incluída nos arquivos remotos antes da troca; `SECURITY.md` atualizado.
- **Tag:** `v0.4-beta` realinhada para o commit final que contém estas correções.

---

## Como relatar um bug novo

1. Abra uma issue no GitHub usando o modelo **Bug report** (aparece ao clicar em *New issue*).
2. Informe o **tipo de jogo** (engine MV ou MZ, gênero), o **aparelho**, a **versão do Knulli** e o **sintoma**.
3. Anexe o `log.txt` do jogo e a pasta 4 do PortLans. **Remova dados pessoais antes de enviar.**
4. Se der para, envie uma foto ou um vídeo curto do problema.
