# Aula completa — Como nasce um port RPG Maker MV/MZ

Esta é a aula de fundo da wiki. O tutorial te ensina **a fazer**; esta aula te ensina **a entender o que você fez**.
Ela foi escrita para quem nunca programou: cada termo técnico é explicado no momento em que aparece e depois volta
no dicionário do final. Não é necessário saber inglês, Linux ou JavaScript para acompanhar.

> **Regra desta aula:** uso pessoal, a partir de uma cópia sua. Aqui não há nome de projeto, link de download de
> conteúdo protegido nem incentivo à distribuição. O objetivo é aprender como a engrenagem funciona.

---

## Sumário

1. Parte 1 — O que é um port, afinal
2. Parte 2 — As três camadas de um port
3. Parte 3 — O mapa de pastas (uma a uma)
4. Parte 4 — A montagem, passo a passo
5. Parte 5 — O que é a runtime `pmjs` e por que ela existe
6. Parte 6 — Plugins: o que são, por que quebram e como são domados
7. Parte 7 — Tela, tiles e CG: a aula do modo nativo
8. Parte 8 — Controles e saves
9. Parte 9 — Para que tipo de projeto serve
10. Parte 10 — Como ler um log como um técnico
11. Parte 11 — Dicionário dos termos técnicos
12. Parte 12 — Exercícios para fixar o aprendizado

---

<a id="aula-1"></a>
## Parte 1 — O que é um port, afinal

**Port** é a ação de adaptar um programa escrito para um ambiente a outro ambiente. Aqui, o programa é um projeto
RPG Maker MV ou MZ exportado para navegador, e o ambiente de destino é um console Linux de 1 GB de RAM com tela
640×480.

Três palavras que costumam ser confundidas:

| Palavra | O que é | O que acontece aqui |
|---|---|---|
| **Emulação** | Um programa imita outro aparelho | Não é o caminho deste projeto |
| **Port nativo** | O código original roda direto no sistema de destino | É o que o PortLans monta |
| **Wrapper** | Uma "caixa" que embrulha o programa para ele encontrar o que precisa | É parte do port: o `.sh`, o `game.gptk` e os plugins `NM_Port*` |

Um port não converte o jogo. Os arquivos continuam sendo os mesmos. O que muda é o **ambiente ao redor deles**:
quem executa as JavaScripts, quais bibliotecas existem, como a tela é desenhada e como os botões viram comandos.

> **Analogia:** o projeto é o ator; o `pmjs` é o palco; os plugins são a iluminação; o launcher é o diretor que diz
> onde o palco fica e como a câmera enquadra. O ator não muda — o cenário é preparado para ele.

---

<a id="aula-2"></a>
## Parte 2 — As três camadas de um port

Sempre pergunte: **em qual camada está o problema?**

### Camada 1 — Os dados do projeto

É o que você colocou na pasta 1: `www/` com `index.html`, `js/`, `data/`, `img/`, `audio/` e `plugins.js`. O script
**não inventa nada aqui**. Ele lê, copia, normaliza e audita.

- Se um arquivo está com assinatura errada (WebP ou JPEG com nome de `.png`), o pmjs não consegue ler — o script
  detecta e avisa.
- Se um `.js` veio truncado de dentro do APK, o script desativa aquele plugin no manifesto, mas **não apaga o arquivo**.
- Se há `.rpgmvp`/`.rpgmvo` criptografados, o script **apenas avisa** — não descriptografa.

### Camada 2 — O executador (runtime)

Aqui é a **runtime `pmjs`**: um executador de JavaScript feito para rodar exportações web de RPG Maker sem um
navegador inteiro. Ela lê o `index.html`, carrega os motores (`rpg_core.js` no MV, `rmmz_core.js` no MZ) e desenha
a cena.

Ela vem como uma imagem `squashfs` que você coloca no aparelho — o repositório **não a inclui**, assim como não
inclui jogos.

### Camada 3 — O sistema de destino

Knulli/ArkOS em ARM64, tela 640×480, cartão exFAT/FAT32. O PortLans prepara essa camada: normaliza pastas, cria
o mapeamento de controles, escreve o launcher, injeta plugins de compatibilidade e guarda a lista do que aprendeu
com logs.

> **Regra de ouro:** erro ao carregar imagem ou áudio = camada 1. Erro de plugin ou de `render-method` = camada 2.
> Controle que não responde ou tela que não enquadra = camada 3.

---

<a id="aula-3"></a>
## Parte 3 — O mapa de pastas (uma a uma)

Tudo acontece em `/storage/emulated/0/PortLans/`.

| Pasta | Quem mexe | O que guarda | O que nunca fazer |
|---|---|---|---|
| `1 - Coloque seu APK aqui` | **Você** | Sua cópia: APK ou pasta do projeto MV/MZ | Não coloque conteúdo de terceiros; o original nunca é alterado |
| `2 - Jogos portados` | **Script** (saída) | Pasta do port + launcher `.sh` | Não apague um port antes de copiar os saves dele |
| `3 - Plugins injetados` | Script + **você** | Cópia dos plugins `NM_Port*.js` e subpasta para seus extras | Não coloque plugin que você não entende sem backup |
| `4 - Log do codigo (Termux)` | Script | Um registro por geração | É o histórico do que o script fez — não é lixo |
| `5 - Correcao de jogo (coloque os logs aqui)` | **Você** | `log.txt` trazido do console | Só logs de texto; nunca saves |
| `6 - Correcoes prontas (pegue aqui, por jogo)` | Script | Relatório, arquivos corrigidos e `COMO_APLICAR.txt` | Leia o relatório antes de copiar qualquer arquivo |
| `_sistema` | Script | Memória: `portlans_atual.sh`, backups, `plugins_bloqueados.json`, mídia | Não edite à mão |

### Subpastas que ensinam o fluxo

- **`1 - .../_ja_portados/`** — o que já foi portado é movido para cá, com timestamp. Serve para você não gerar duas
  vezes o mesmo port sem perceber.
- **`3 - Plugins injetados/Seus plugins extras (opcional)/`** — plugins seus são copiados e registrados em todo port
  novo; os reconhecidamente incompatíveis com o pmjs são recusados com aviso.
- **`5 - .../_ja_lidos/`** — logs já processados.
- **`6 - .../_anteriores/`** — correções antigas do mesmo projeto, para você voltar atrás.

> **Saves:** ficam no perfil dentro da pasta do port no console. O PortLans trabalha sempre sobre uma **cópia**, e
> a correção nunca tira o jogo da pasta. Ainda assim, faça backup antes de mexer em qualquer arquivo.

---

<a id="aula-4"></a>
## Parte 4 — A montagem, passo a passo

Cada etapa aparece no log como `[n/8]`.

### [1/8] Origem — abrir a embalagem e reconhecer a engine

Se a entrada é um **APK**, o script extrai só `assets/www/`. Se é uma **pasta**, localiza a raiz (`www/` ou a pasta
com `js/` e `data/`). Em seguida decide:

- existe `rpg_core.js`? É **MV**.
- existe `rmmz_core.js`? É **MZ**.
- não existe nenhum dos dois? O port é recusado com aviso. Outras engines não são suportadas aqui.

> **Por que reconhecer a engine primeiro:** MV e MZ têm motores diferentes, nomes de arquivos diferentes e regras
> de resolução diferentes. Aplicar o remendo de um no outro quebra o jogo.

### [2/8] Normalização — limpar sem mexer no conteúdo

Padroniza pastas, remove sobras e **audita criptografia**. Arquivos protegidos são identificados e citados no log,
nunca abertos à força.

### [3/8] Imagens — conferir a assinatura real

O pmjs é exigente: um `.png` que na verdade é WebP ou JPEG renomeado falha ao carregar. O script lê a **assinatura**
(primeiros bytes do arquivo) e converte `.webp → .png`. Com `--pngquant`, PNGs pesados são otimizados sem mudar
nomes nem dimensões.

> **Palavra nova — assinatura:** os primeiros bytes de um arquivo que dizem "eu sou PNG", "eu sou JPEG" etc.
> O nome do arquivo é só etiqueta; a assinatura é a identidade de verdade.

### [4/8] Configuração e plugins — o coração do port

Aqui o script ajusta `package.json`, `pmjs.config.json` e `System.json`, audita o `plugins.js`, desativa plugins
incompatíveis, classifica o perfil do projeto e injeta os plugins `NM_Port*`.

Em MZ, entra o **modo nativo 640×480** (detalhes na Parte 7). Os plugins do PortLans fazem coisas como:

- centralizar CGs e enquadrá-las na tela;
- travar o arredondamento dos pontos do cenário;
- evitar que um plugin recrie o mesmo objeto de animação milhares de vezes;
- vigiar o uso de CPU e reiniciar o loop se ele parar.

### [5/8] Extras — diagnóstico e abertura

`--diag` acrescenta um medidor de FPS/memória. `--intro` liga uma abertura própria com mídia sua em
`_sistema/midia`. Nada disso é obrigatório.

### [6/8] Controles e lançador

É gerado o `game.gptk` (tradução dos botões) e o `.sh` que inicia a runtime. O `.sh` é um script de texto, não um
programa compilado — por isso você pode abri-lo e ler.

### [7/8] Auditoria final

Confere compatibilidade, confirma o Guardian (o vigia que protege contra travamento) e avisa se algum plugin foi
bloqueado. O bloqueio é aprendizado: vai parar em `_sistema/plugins_bloqueados.json`.

### [8/8] Entrega

A mensagem final aponta a pasta e o `.sh` que devem ser copiados juntos para `roms/ports/` do console, mesclando com
o que já existe e sem apagar saves.

---

<a id="aula-5"></a>
## Parte 5 — O que é a runtime `pmjs` e por que ela existe

Um export web de RPG Maker foi feito para rodar dentro de um navegador: ele pede `index.html`, carrega dezenas de
`.js`, lê JSONs e desenha com WebGL ou Canvas. Um navegador completo consome memória e CPU demais para 1 GB.

A runtime `pmjs` é um executador menor, feito para esse caso específico. Ela:

- entende a estrutura de pastas de um export MV/MZ;
- lê o `plugins.js` (o **manifesto** dos plugins) e carrega só o que está com `status:true`;
- fornece o que o jogo espera do navegador — canvas, eventos de toque, áudio;
- aceita ajustes via `pmjs.config.json`, como resolução e caminhos.

> **Por que isso importa para você:** quando um plugin falha dentro do pmjs, o erro não aparece como no Chrome. Ele
> aparece no `log.txt` do port. Aprender a ler esse log é a habilidade mais valiosa desta aula.

A runtime é um arquivo `squashfs` que você fornece. O repositório não a inclui, não a baixa e não a escolhe — mesma
filosofia do NW.js no repositório irmão: quem fornece, decide.

---

<a id="aula-6"></a>
## Parte 6 — Plugins: o que são, por que quebram e como são domados

**Plugin** é um arquivo `.js` que acrescenta ou substitui comportamento do motor do RPG Maker. O `plugins.js` é a
lista que diz quais estão ativos.

### Por que um plugin quebra no console

Três motivos aparecem quase sempre:

1. **Chamada que o pmjs não tem.** O plugin usa uma função do navegador que a runtime não implementa. Exemplo clássico:
   `Element.dataset` — um jeito de guardar atributos num elemento HTML. No pmjs pode não existir. O PortLans escreve
   um **polyfill** (um pedacinho de código que implementa a função) no `NM_PortCompat.js`.
2. **Override agressivo.** O plugin substitui uma função interna do motor, como `_renderWebGL`. A runtime tem uma
   lista de capacidades nativas e recusa certas substituições. O erro no log diz `unsupported native capability`.
   Nesse caso o plugin é **desativado no manifesto**, mas o arquivo é preservado.
3. **JS truncado.** O APK veio com o plugin pela metade. O script checa a sintaxe antes de portar e desativa o que
   está quebrado — nunca apaga.

### A blocklist — memória que aprende

`_sistema/plugins_bloqueados.json` guarda plugins que falharam. Um plugin só entra na blocklist **global** quando
falha em dois projetos diferentes — uma falha isolada pode ser culpa do projeto, não do plugin. Isso evita
"aprender errado".

Quando uma correção por log descobre um plugin culpado, a correção pronta vai para a pasta 6 com o plugin em
`status:false` e o arquivo mantido. Você pode reativar depois, mas agora sabe o que acontece.

> **Palavra nova — `status:false`:** o plugin continua no disco, mas o manifesto diz para não carregá-lo. É o equivalente
> a desligar um aparelho sem jogá-lo fora.

---

<a id="aula-7"></a>
## Parte 7 — Tela, tiles e CG: a aula do modo nativo

Esta é a parte mais técnica — e a mais bonita quando você entende.

### O problema: esticar um desenho feito para outra tela

A tela do console tem exatamente **640×480 pontos**. Muitos projetos MZ declaram 1200×675. O caminho antigo era
esticar a imagem para caber. O fator não é inteiro nem igual nos dois eixos:

```
0,7843 no eixo X  /  0,7692 no eixo Y
```

Quando você estica com fator fracionário, um ponto do desenho cai "entre" dois pontos da tela. O resultado são
linhas escuras entre os quadradinhos do cenário que **piscam quando o personagem anda**. Não é bug do projeto: é
reamostragem.

### A solução: resolução nativa

No modo nativo, o `System.json` e o `pmjs.config.json` passam a declarar **640×480**, que é a tela exata. O plugin
`NM_PortStretch` para de esticar e o `rmmz_core.js` mantém `Math.ceil` + `NEAREST` (pixel-perfect 1:1). Sem
reamostragem, não há fresta piscando.

> **`NEAREST` vs `LINEAR`:** são dois modos de "ampliar" uma imagem. `NEAREST` copia o ponto mais próximo — mantém
> as bordas duras e os pixels exatos. `LINEAR` mistura pontos vizinhos — fica mais suave, mas cria a reamostragem que
> causa as frestas. Para pixel art, `NEAREST` é o certo.

### O custo: ver menos mapa

Com resolução nativa, a câmera enxerga menos cenário (~13×10 quadradinhos). O PortLans resolve isso reduzindo o
`tileSize` de 48 para **30** — um múltiplo exato que mantém a proporção. Cada quadradinho do tileset é redimensionado
**isoladamente**, para que um quadro de animação não "sangre" no quadro seguinte. Resultado: ~21×16 quadradinhos
visíveis, sem piscar.

### As CGs

**CG** é uma imagem grande de cena, normalmente 1920×1080. Em vez de deixá-la presa no canto, o plugin calcula o
enquadramento com `Math.max` ( modo *cover*), multiplica por `0,9` e aplica um pequeno deslocamento horizontal
(`CG_SHIFT_X=-40`). Ela fica centrada, com margem, sem faixas pretas.

Tudo isso vem ligado por padrão em MZ. Para ver o comportamento antigo: `--sem-mz-native`. Para ajustar: `--tile=30`
e `--cg-shift=-40`.

---

<a id="aula-8"></a>
## Parte 8 — Controles e saves

O console não tem mouse, e um RPG Maker espera toque. O `gptokeyb` lê o `game.gptk`:

| Botão | Ação |
|---|---|
| D-pad | Move o cursor / navega pelo menu |
| A | Confirma |
| B | Volta |
| L1 / R1 | Atalhos de página |
| Start / Select | Menu / atalho do sistema |

Sobre saves: a correção e a geração trabalham sobre **cópias**. Ainda assim, antes de aplicar qualquer arquivo da
pasta 6, copie a pasta do port para um lugar seguro. Regra simples: **backup primeiro, pergunta depois**.

---

<a id="aula-9"></a>
## Parte 9 — Para que tipo de projeto serve

| Tipo de projeto | Serve? | O que acontece |
|---|---|---|
| RPG Maker **MV** exportado para web / APK | **Sim** | Detectado por `rpg_core.js` |
| RPG Maker **MZ** exportado para web / APK | **Sim** | Detectado por `rmmz_core.js`; recebe modo nativo |
| Projeto MZ com plugins incompatíveis com pmjs | **Sim, com desativação** | Arquivo preservado, manifesto ajustado |
| Projeto com áudio/imagens pesados | **Depende** | Pode ficar lento; use `--pngquant` quando couber |
| TyranoScript / HTML5 puro | **Não** | Use o repositório irmão, com NW.js |
| Unity, Godot, LÖVE, outros motores | **Não** | O script não reconhece a estrutura e recusa |
| Conteúdo criptografado (`.rpgmvp`, `.rpgmvo`) | **Não** | O script avisa e não descriptografa |

> **Como saber se é MV ou MZ:** abra a pasta `js/` do projeto. Se houver `rpg_core.js`, é MV. Se houver
> `rmmz_core.js`, é MZ. Se não houver nenhum, não é RPG Maker desta família.

---

<a id="aula-10"></a>
## Parte 10 — Como ler um log como um técnico

| Padrão no log | Significado provável | O que fazer |
|---|---|---|
| `plugins.js` vazio ou ausente | Manifesto não foi lido | Confira se a raiz do projeto foi encontrada |
| `unsupported native capability: render.render-method` | Plugin substituiu função interna proibida | Desativar o plugin no manifesto, preservar o arquivo |
| `Cannot set properties of undefined (setting 'imgCold')` | Falta `Element.dataset` | Aplicar polyfill no `NM_PortCompat.js` |
| `SyntaxError: Unexpected end of input` | `.js` truncado dentro do APK | Restaurar plugin completo ou desativar |
| PNG com assinatura WebP/JPEG | Extensão mentindo sobre o conteúdo | Converter para PNG real |
| CPU em 98–99%, `SpineMesh` crescendo | Plugin recria modelo sem parar | Aplicar correção de Spine/Picture |
| `BOOT OK` e `SAUDE=SAUDAVEL` | Nada a corrigir | Não mexa: o problema pode ser expectativa de desempenho |

> **Leia o `COMO_APLICAR.txt` da pasta 6 antes de copiar.** Ele diz exatamente quais arquivos vão, quais ficam
> desativados e o que preservar.

---

<a id="aula-11"></a>
## Parte 11 — Dicionário dos termos técnicos

| Termo | Significado em linguagem simples | Onde aparece |
|---|---|---|
| **port** | Adaptação de um programa para outro sistema | Todo o projeto |
| **runtime** | Programa que executa o código do projeto | `pmjs` |
| **`pmjs`** | Executador de JavaScript para exports web de RPG Maker | Destino |
| **engine** | Motor do jogo; aqui, RPG Maker MV ou MZ | Etapa 1 |
| **MV** | RPG Maker MV — motor `rpg_core.js` | Detecção |
| **MZ** | RPG Maker MZ — motor `rmmz_core.js` | Modo nativo |
| **APK** | Pacote Android; internamente um ZIP | Pasta 1 |
| **`assets/www`** | Onde o projeto mora dentro do APK | Etapa 1 |
| **`www/`** | Raiz do export web | Camada 1 |
| **`plugins.js`** | Manifesto: lista de plugins ativos | Etapa 4 |
| **plugin** | Arquivo `.js` que acrescenta/muda comportamento | Etapa 4 |
| **`NM_Port*`** | Plugins injetados pelo PortLans | Pasta 3 |
| **`status:false`** | Plugin desligado no manifesto, arquivo preservado | Correção |
| **blocklist** | Lista de plugins que já falharam | `_sistema` |
| **polyfill** | Código que implementa função que o ambiente não tem | `NM_PortCompat` |
| **`dataset`** | Atributos extras em elementos HTML | Erro comum |
| **override** | Substituir uma função do motor | Erro de `render-method` |
| **`_renderWebGL`** | Função interna que desenha com WebGL | Conflito de plugin |
| **assinatura** | Primeiros bytes que identificam o tipo real do arquivo | Etapa 3 |
| **WebP / PNG** | Formatos de imagem; um pode estar com nome do outro | Etapa 3 |
| **tile** | Quadradinho do cenário | Modo nativo |
| **tilemap** | Conjunto de quadradinhos que forma o mapa | Piso |
| **`tileSize`** | Tamanho de cada quadradinho (48 → 30) | Ajuste fino |
| **CG** | Imagem grande de cena | Enquadramento |
| **`NEAREST` / `LINEAR`** | Modos de ampliar imagem; o segundo mistura pontos | Piso piscante |
| **`Math.ceil`** | Arredondar para cima — mantém pontos inteiros | Pixel-perfect |
| **resolução nativa** | Desenhar exatamente na tela do aparelho, sem esticar | Modo MZ |
| **`System.json`** | Configuração de resolução do MZ | Etapa 4 |
| **`pmjs.config.json`** | Configuração da runtime | Etapa 4 |
| **Guardian** | Vigia que detecta travamento e reinicia o loop | Auditoria |
| **`squashfs`** | Formato de imagem de sistema; usado pela runtime | Fornecida por você |
| **`gptokeyb`** | Tradutor de botões do console | Controles |
| **`game.gptk`** | Arquivo de mapeamento dos botões | Dentro do port |
| **`.sh`** | Script de lançamento em texto | Saída |
| **shebang** | Primeira linha que diz qual interpretador usar | Launcher |
| **log** | Registro do que aconteceu | Pastas 4 e 5 |
| **`BOOT OK`** | O jogo chegou à cena inicial | Log saudável |
| **`SAUDE=SAUDAVEL`** | Nenhuma falha detectada pelo Guardian | Log saudável |
| **criptografia / `.rpgmvp`** | Arquivo protegido; o script só avisa | Auditoria |
| **downgrade** | Voltar para versão mais antiga sem querer | Proteção do atualizador |
| **hash / SHA256** | Impressão digital de um arquivo, usada para conferir integridade | Atualização |
| **PortMaster** | Catálogo de ports — **não** é destino destes ports | Regras do projeto |
| **Knulli / ArkOS** | Sistemas de console onde o port roda | Destino |

---

<a id="aula-12"></a>
## Parte 12 — Exercícios para fixar o aprendizado

1. **Descubra a engine.** Abra a `js/` de um projeto seu e diga se é MV ou MZ, e qual arquivo provou isso.
2. **Leia o `plugins.js`.** Conte quantos plugins estão ativos e quantos `status:false`. Procure o nome de um que
   o PortLans tenha desativado e tente explicar por quê.
3. **Desenhe o esticamento.** Num papel, desenhe uma grade 2×2 e tente encaixar um pontinho no meio. Você vai ver
   por que o fator fracionário cria frestas.
4. **Compare `--tile=48` com `--tile=30`.** Gere dois ports de cópias diferentes e veja a diferença de visão do mapa.
5. **Traga um log e leia o Guardian.** Coloque um `log.txt` na pasta 5, rode `correcao` e tente prever o veredito
   antes de abrir o `COMO_APLICAR.txt`.
6. **Teste o limite.** Rode com `--diag` e compare os números com a tabela de compatibilidade. Aprenda a diferença
   entre "meu projeto é pesado" e "o hardware limita".

> **Meta desta aula:** quando algo der errado, você deve conseguir dizer *em qual camada* está o problema, *qual
> arquivo* o representa e *qual linha do log* provou isso. Isso é conhecimento de verdade — não decorar comando.

---

## Continue aprendendo

- [Como funciona — as 8 etapas](https://github.com/yuki-bits/PortLans-RPGMAKER-MV-MZ/blob/main/docs/COMO-FUNCIONA.md) — versão resumida, com as opções avançadas.
- [Correção automática por log](https://github.com/yuki-bits/PortLans-RPGMAKER-MV-MZ/blob/main/docs/CORRECAO-AUTOMATICA.md) — como o bloqueio de plugins é aprendido.
- [Tutorial completo](https://github.com/yuki-bits/PortLans-RPGMAKER-MV-MZ/blob/main/docs/TUTORIAL.md) — o passo a passo para quem está começando agora.
- [Compatibilidade](https://github.com/yuki-bits/PortLans-RPGMAKER-MV-MZ/blob/main/COMPATIBILIDADE.md) — o teto medido e por que ele existe.

<div class="aviso-final">
<p class="aviso-titulo">Aviso final — esta aula é viva</p>
<p>A base desta aula veio de uma <strong>vivência real</strong>: o que funcionou, na prática, para eu conseguir jogar
<strong>meus próprios projetos</strong> no portátil. Cada explicação aqui nasceu de um teste no aparelho, de um log
lido e de um problema resolvido — não de um manual copiado.</p>
<p>Conforme eu vou aprendendo, esta parte da wiki <strong>vai sendo atualizada</strong>. Se eu achar uma rota de
otimização que melhore o desempenho, o motivo da mudança entra aqui: o que mudou, por que mudou e o que ficou igual.
Se surgir outro jeito de rodar que funcione melhor, ele entra com a mesma transparência.</p>
<p>Por isso, volte de tempos em tempos. Esta aula não é ponto final — é o registro aberto do que deu certo e do que
aprendemos pelo caminho.</p>
</div>
